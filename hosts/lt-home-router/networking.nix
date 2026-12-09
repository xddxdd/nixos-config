{
  pkgs,
  lib,
  config,
  ...
}:
{
  boot.availableKernelModules = [
    "8021q"
    "bridge"
    "macvlan"
    "sch_cake"
  ];

  # VLAN netdevs
  systemd.network.netdevs = {
    # VLAN for homelab hosts
    "eth0.1" = {
      netdevConfig = {
        Kind = "vlan";
        Name = "eth0.1";
      };
      vlanConfig.Id = 1;
    };

    # VLAN for isolated devices
    "eth0.2" = {
      netdevConfig = {
        Kind = "vlan";
        Name = "eth0.2";
      };
      vlanConfig.Id = 2;
    };

    # VLAN routed through the WARP tunnel
    "eth0.3" = {
      netdevConfig = {
        Kind = "vlan";
        Name = "eth0.3";
      };
      vlanConfig.Id = 3;
    };

    # VLAN for IoT devices
    "eth0.5" = {
      netdevConfig = {
        Kind = "vlan";
        Name = "eth0.5";
      };
      vlanConfig.Id = 5;
    };

    # VLAN for WAN
    "eth1.201" = {
      netdevConfig = {
        Kind = "vlan";
        Name = "eth1.201";
      };
      vlanConfig.Id = 201;
    };

    # Bridge for WAN to access ONT WebUI
    eth1-br = {
      netdevConfig = {
        Kind = "bridge";
        Name = "eth1-br";
      };
    };
  };

  systemd.network.networks = {
    # Parent interface for VLANs
    eth0 = {
      matchConfig.Name = "eth0";
      networkConfig.VLAN = [
        "eth0.1"
        "eth0.2"
        "eth0.3"
        "eth0.5"
      ];
      address = [
        "192.168.0.1/24"
        "2001:470:e997::1/64"
        "fc00:192:168::1/64"
        # lt-home-lancache backward compatibility
        "192.168.0.4/24"
      ];
      routes = [
        {
          # LTE IPs for lt-home-lte
          Destination = "192.168.4.0/24";
          Gateway = "192.168.0.9";
        }
        {
          # LTE IPs for lt-home-lte
          Destination = "2001:470:e997:4000::/52";
          Gateway = "fc00:192:168::9";
        }
      ];
      networkConfig.IPv6SendRA = "yes";
      ipv6SendRAConfig = {
        EmitDNS = true;
        DNS = "2001:470:e997::1";
        Managed = true;
        OtherInformation = true;
      };
      ipv6Prefixes = [ { Prefix = "2001:470:e997::/64"; } ];
    };

    # VLAN interfaces with static IPs
    "eth0.1" = {
      matchConfig.Name = "eth0.1";
      address = [
        "192.168.1.1/24"
        "2001:470:e997:1::1/64"
        "fc00:192:168:1::1/64"
      ];
      networkConfig.IPv6SendRA = "yes";
      ipv6SendRAConfig = {
        EmitDNS = true;
        DNS = "2001:470:e997:1::1";
        Managed = true;
        OtherInformation = true;
      };
      ipv6Prefixes = [ { Prefix = "2001:470:e997:1::/64"; } ];
    };
    # VLAN 2 is isolated from the internet: it gets a global prefix like the
    # other LAN VLANs for addressing, but the firewall never forwards it
    # anywhere.
    "eth0.2" = {
      matchConfig.Name = "eth0.2";
      address = [
        "192.168.2.1/24"
        "2001:470:e997:2::1/64"
        "fc00:192:168:2::1/64"
      ];
      networkConfig.IPv6SendRA = "yes";
      ipv6SendRAConfig = {
        EmitDNS = true;
        DNS = "2001:470:e997:2::1";
        Managed = true;
        OtherInformation = true;
      };
      ipv6Prefixes = [ { Prefix = "2001:470:e997:2::/64"; } ];
    };
    # VLAN 3 reaches the internet only through the WARP tunnel, which carries
    # IPv6 as well.
    "eth0.3" = {
      matchConfig.Name = "eth0.3";
      address = [
        "192.168.3.1/24"
        "2001:470:e997:3::1/64"
        "fc00:192:168:3::1/64"
      ];
      networkConfig.IPv6SendRA = "yes";
      ipv6SendRAConfig = {
        EmitDNS = true;
        DNS = "2001:470:e997:3::1";
        Managed = true;
        OtherInformation = true;
      };
      ipv6Prefixes = [ { Prefix = "2001:470:e997:3::/64"; } ];
    };
    "eth0.5" = {
      matchConfig.Name = "eth0.5";
      address = [
        "192.168.5.1/24"
        "2001:470:e997:5::1/64"
        "fc00:192:168:5::1/64"
      ];
      networkConfig.IPv6SendRA = "yes";
      ipv6SendRAConfig = {
        EmitDNS = true;
        DNS = "2001:470:e997:5::1";
        Managed = true;
        OtherInformation = true;
      };
      ipv6Prefixes = [ { Prefix = "2001:470:e997:5::/64"; } ];
    };

    # WAN interface
    eth1 = {
      matchConfig.Name = "eth1";
      networkConfig = {
        Bridge = [ "eth1-br" ];
        VLAN = [ "eth1.201" ];
      };
    };

    "eth1.201" = {
      matchConfig.Name = "eth1.201";
      networkConfig = {
        DHCP = "yes";
        IPv6AcceptRA = "no";
      };
      cakeConfig = {
        Bandwidth = "1G";
        FlowIsolationMode = "dual-src-host";
        NAT = true;
        PriorityQueueingPreset = "diffserv8";
      };
    };

    # WAN ONT WebUI access
    eth1-br.matchConfig.Name = "eth1-br";

    # WAN IPv6 Tunnel
    henet.cakeConfig = {
      Bandwidth = "1G";
      FlowIsolationMode = "dual-src-host";
      NAT = true;
      PriorityQueueingPreset = "diffserv8";
    };
  };

  lantian.netns.ont-webui-proxy = {
    ipSuffix = "254";
    postStart = ''
      ip link add link eth1-br name ont-macvlan type macvlan mode bridge
      ip link set dev ont-macvlan netns ont-webui-proxy
      ip netns exec ont-webui-proxy ip link set dev ont-macvlan up
      ip netns exec ont-webui-proxy ip addr add 192.168.1.2/24 dev ont-macvlan

      ip netns exec ont-webui-proxy ${lib.getExe pkgs.nftables} -f- <<EOF
      table inet ont-webui-proxy {
        chain prerouting {
          type nat hook prerouting priority dstnat; policy accept;
          fib daddr type local iifname eth0 dnat ip to 192.168.1.1
        }

        chain postrouting {
          type nat hook postrouting priority srcnat; policy accept;
          oifname ont-macvlan masquerade
        }
      }
      EOF
    '';
  };

  lantian.firewall.zones = {
    LAN.forwardTo = [ "NETNS_ONT_WEBUI_PROXY" ];
    LTNET.forwardTo = [ "NETNS_ONT_WEBUI_PROXY" ];
  };

  systemd.services.netns-instance-ont-webui-proxy = {
    after = [ "network.target" ];
    requires = [ "network.target" ];
  };

  networking.henet = {
    enable = true;
    remote = "216.218.226.238";
    addresses = [
      "2001:470:a:3af::2/64"
      "2001:470:b:3af::1/64"
      "2001:470:e997::1/48"
    ];
    gateway = "2001:470:a:3af::1";
    attachToInterface = "eth1.201";
  };

  # usque-tun creates the TUN interface but no routes, and VLAN 3 is steered
  # into it through a dedicated table so the main table and every other
  # source keep their normal uplink. LAN-side destinations stay on the main
  # table, which leaves the firewall free to reject them; everything else
  # from VLAN 3 takes the tunnel.
  lantian.usque-tun = {
    enable = true;
    defaultRouteIPv4 = false;
    defaultRouteIPv6 = false;
  };
  systemd.services.usque-tun.postStart = lib.mkIf config.lantian.usque-tun.enable (
    lib.mkAfter ''
      ip route replace default dev usque table 100
      ip -6 route replace default dev usque table 100

      ip rule del from 192.168.3.0/24 to 192.168.0.0/16 lookup main 2>/dev/null || true
      ip rule add from 192.168.3.0/24 to 192.168.0.0/16 lookup main priority 900
      ip rule del from 192.168.3.0/24 lookup 100 2>/dev/null || true
      ip rule add from 192.168.3.0/24 lookup 100 priority 1000

      ip -6 rule del from 2001:470:e997:3::/64 to 2001:470:e997::/48 lookup main 2>/dev/null || true
      ip -6 rule add from 2001:470:e997:3::/64 to 2001:470:e997::/48 lookup main priority 900
      ip -6 rule del from 2001:470:e997:3::/64 lookup 100 2>/dev/null || true
      ip -6 rule add from 2001:470:e997:3::/64 lookup 100 priority 1000
    ''
  );

  services.networkd-dispatcher = {
    enable = true;
    rules.trigger-inadyn = {
      onState = [ "routable" ];
      script = ''
        #!${pkgs.runtimeShell}
        if [ "$IFACE" = "eth1" ]; then
          echo "Restarting inadyn ..."
          systemctl restart --no-block inadyn.service
        fi
        exit 0
      '';
    };
  };
}
