{
  config,
  LT,
  lib,
  ...
}:
let
  # Port forwards from the public IP to the homelab host; LAN clients
  # reaching the public IP hit the same forwards (hairpin NAT).
  hairpinPorts = {
    tcpPorts."31080-31089" = {
      type = "forward";
      ipv4 = "192.168.0.2";
    };
    udpPorts."22547" = {
      type = "forward";
      ipv4 = "192.168.0.2";
    };
  };

  # CoreDNS hijacks DNS aimed at this host into a netns, so every zone whose
  # clients resolve through the router needs that netns as a forward target.
  # coredns.nix wires the same edge up for LAN and LTNET itself.
  dnsZone = lib.optional (builtins.hasAttr "NETNS_COREDNS_CLIENT" config.lantian.firewall.zones) "NETNS_COREDNS_CLIENT";
in
{
  lantian.firewall.presets = {
    # Generic presets that don't apply to this router
    dn42.enable = false;
    ltnet-fallback-snat.enable = false;
    masquerade.enable = false;

    kms-redirect.lanInterfaces = [
      ''"eth0*"''
      ''"zt*"''
    ];

    # Block IPv6 from Quantum Fiber
    block-ipv6 = {
      enable = true;
      interfaces = [ ''"eth1*"'' ];
    };

    dns-redirect = {
      enable = true;
      netns = "coredns-client";
      lanInterfaces = [ ''"eth0*"'' ];
    };

    masquerade-outbound = {
      enable = true;
      excludeInterfaces = [
        ''"eth0*"''
        ''"lo"''
      ];
    };

  };

  lantian.firewall.zones = {
    # eth0* is the LAN side of this router, even though it matches the WAN
    # eth* prefix; eth1* is the actual WAN uplink.
    # Hairpin NAT: LAN clients reaching the router's public IP hit the same
    # forwards as WAN clients.
    #
    # This zone keeps its interface wildcard on purpose: ZONE_LAN_INTERFACES
    # doubles as the "every eth0-side interface" forward target, which is how
    # the CoreDNS netns answers DNS for clients on all VLANs. Each VLAN has its
    # own lower-priority zone below, so VLAN traffic never reaches this chain
    # for input or forwarding decisions.
    LAN = hairpinPorts // {
      interfaces = [ "eth0" ];
      forwardTo = [
        "VLAN1"
        "VLAN2"
        "VLAN3"
        "VLAN5"
      ];
    };
    WAN = hairpinPorts // {
      interfaces = lib.mkForce [
        "eth1"
        "henet"
      ];
    };
    # henet is the IPv6 tunnel; its input was never filtered by the old
    # WAN zone, so keep it accept-all and only forward the explicit port
    # forward.
    HENET = {
      priority = 90;
      interfaces = [ "henet" ];
      inputPolicy = "accept";
      udpPorts."22547" = {
        type = "forward";
        ipv6 = "2001:470:e997::2";
      };
    };
    # Trusted server VLAN. Reachable services on this host are inherited from
    # the LAN zone so per-service port declarations stay in their own modules;
    # forwarding is everything except the LAN zone.
    VLAN1 = {
      priority = 12;
      interfaceWildcard = false;
      interfaces = [ "eth0.1" ];
      tcpPorts = lib.filterAttrs (_: p: p.type == "local") config.lantian.firewall.zones.LAN.tcpPorts;
      udpPorts = lib.filterAttrs (_: p: p.type == "local") config.lantian.firewall.zones.LAN.udpPorts;
      forwardTo = [
        "WAN"
        "LTNET"
        "VLAN2"
        "VLAN3"
        "VLAN5"
      ]
      ++ dnsZone;
    };
    # Isolated devices: no forwarding at all, so nothing reaches the internet
    # or another VLAN from here. The CoreDNS netns is the only forward target,
    # which is what makes DHCP clients on this VLAN able to resolve names;
    # LAN, LTNET and VLAN1 zones may forward in.
    VLAN2 = {
      priority = 10;
      interfaceWildcard = false;
      interfaces = [ "eth0.2" ];
      forwardTo = dnsZone;
    };
    # WARP devices: the only permitted egress is the usque tunnel, which the
    # policy routing in networking.nix makes the route for this source range.
    VLAN3 = {
      priority = 11;
      interfaceWildcard = false;
      interfaces = [ "eth0.3" ];
      forwardTo = [ "WARP" ] ++ dnsZone;
    };
    # IoT devices: internet only. Nothing in this zone's forward chain matches
    # another eth0* interface, so egress stops here; input is limited to
    # DHCPv6, ICMP and the ephemeral range.
    VLAN5 = {
      priority = 13;
      interfaceWildcard = false;
      interfaces = [ "eth0.5" ];
      forwardTo = [ "WAN" ] ++ dnsZone;
    };
    # usque is deliberately not part of the WAN zone on this host, because WAN
    # is narrowed to the physical uplinks; list the tunnel so inbound traffic
    # from the WARP side is rejected instead of falling through to the base
    # chain's accept policy.
    WARP = {
      priority = 40;
      interfaceWildcard = false;
      interfaces = [ "usque" ];
    };
    LTNET.forwardTo = [ "VLAN2" ];
    DN42.enable = false;
    WAN_CN_BLOCKED.enable = false;
  };

  # IPv6 addresses of hosts on the same home-lan interconnect; hosts
  # without an interconnect IPv6 (e.g. lt-dell-wyse) contribute nothing.
  lantian.firewall.ipsets.LAN_HOSTS_IPV6 = {
    type = "ipv6_addr";
    flags = [
      "constant"
      "interval"
    ];
    elements = lib.map (h: h.interconnect.IPv6) (
      lib.filter (h: h.interconnect.name == LT.this.interconnect.name && h.interconnect.IPv6 != null) (
        builtins.attrValues LT.hosts
      )
    );
  };

  lantian.firewall.chains = {
    FILTER_FORWARD.rules = [
      {
        # Access to the router itself is input-chain traffic and never hits
        # the forward hook; accept it here explicitly so the zone forward
        # policies can never catch it.
        priority = LT.firewallPriorities.preService;
        text = "fib daddr type local accept";
      }
      {
        # Whitelist config-managed hosts with IPv6 addresses in the home /48,
        # scoped to the public ingress interface so VLAN isolation rules
        # below keep applying to LAN-internal traffic.
        priority = LT.firewallPriorities.preService;
        text = ''iifname "henet" ip6 daddr @LAN_HOSTS_IPV6 accept'';
      }
    ];
    NAT_POSTROUTING.rules = [
      # WARP only routes its own tunnel address back to us, so VLAN 3 traffic
      # has to leave the tunnel with the address nativetun assigned to it.
      {
        priority = LT.firewallPriorities.early;
        text = ''iifname "eth0.3" oifname "usque" masquerade'';
      }
      # Avoid using ZeroTier as return path
      {
        priority = LT.firewallPriorities.preService;
        text = ''meta nfproto ipv4 iifname "ns-*" oifname "eth0*" masquerade'';
      }
      # ZeroTier clients reaching the home LAN through the router need a
      # LAN-side source address so hosts whose default route is a VPN tunnel
      # still send replies back over eth0*.
      {
        priority = LT.firewallPriorities.preService;
        text = ''meta nfproto ipv4 iifname "zt*" oifname "eth0*" masquerade'';
      }
      # Hairpin NAT for LAN clients reaching the router's public IP.
      {
        priority = LT.firewallPriorities.service;
        text = ''meta iifname "eth0" oifname "eth0" masquerade'';
      }
      {
        priority = LT.firewallPriorities.terminal;
        text = ''oifname "henet" ip6 saddr fc00:192:168::/48 snat ip6 prefix to 2001:470:e997::/48'';
      }
    ];
  };

  # Preserve the old block-outbound-src-ports behavior for this host: drop
  # locally-generated SSDP/mDNS (sport 5353) leaving via the WAN interface.
  lantian.firewall.chains.ZONE_WAN_OUTPUT.rules = [
    {
      priority = LT.firewallPriorities.early;
      text = ''
        tcp sport ${LT.portStr.mDNS} drop
        udp sport ${LT.portStr.mDNS} drop
      '';
    }
    {
      priority = LT.firewallPriorities.terminal;
      text = "return";
    }
  ];
  lantian.firewall.chains.FILTER_OUTPUT.rules = [
    {
      priority = LT.firewallPriorities.terminal;
      text = ''fib saddr type local oifname "eth1*" jump ZONE_WAN_OUTPUT'';
    }
  ];
}
