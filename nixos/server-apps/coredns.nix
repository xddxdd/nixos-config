{
  pkgs,
  lib,
  LT,
  config,
  inputs,
  ...
}:
let
  netns = config.lantian.netns.coredns-authoritative;

  # DNSSEC key file names parsed from the sops-encrypted nixos-secrets
  # keyset; each gets a sops secret declaration, and private halves are
  # passed as systemd credentials.
  dnssecKeyNames = builtins.map (l: lib.trim (builtins.head (lib.splitString ":" l))) (
    builtins.filter (lib.hasPrefix "    K") (
      lib.splitString "\n" (builtins.readFile (inputs.secrets + "/common/dnssec.yaml"))
    )
  );

  corednsConfig =
    let
      dnssec =
        key:
        if key != null then
          ''
            dnssec {
              key file "$CREDENTIALS_DIRECTORY/${key}.private"
            }
          ''
        else
          "";
      forwardZone = zone: dnssecKey: ''
        ${zone} {
          any
          bufsize 1232
          loadbalance round_robin
          prometheus ${config.lantian.netns.coredns-authoritative.ipv4}:${LT.portStr.Prometheus.CoreDNS}
          forward . 127.0.0.1:${LT.portStr.DNSLocal}
          ${dnssec dnssecKey}
        }
      '';
      # The dn42 plugin reads the registry on every query, so syncing it needs
      # no reload. The plugin never synthesizes SOA or apex NS and hands every
      # negative answer to the next plugin, which must reply authoritatively
      # with an SOA owned by the zone apex; records supplies that from the
      # Corefile while all delegation data still comes from the registry.
      dn42Registry = "/nix/sync-servers/ltnet-registry/dn42";
      dn42Apex = zone: ns: ''
        records ${zone} {
          @ IN SOA ns-anycast.lantian.dn42. lantian.lantian.dn42. 1 14400 3600 1209600 7200
          ${lib.concatStringsSep "\n    " (map (n: "@ IN NS ${n}.") ns)}
        }
      '';
      dn42Zone = mode: zone: ''
        ${zone} {
          any
          bufsize 1232
          loadbalance round_robin
          prometheus ${config.lantian.netns.coredns-authoritative.ipv4}:${LT.portStr.Prometheus.CoreDNS}
          dn42 ${mode} ${zone}. {
            registry ${dn42Registry}
          }
          ${dn42Apex zone [ ]}
        }
      '';
      dn42AsnZone = ''
        asn.lantian.dn42 {
          any
          bufsize 1232
          loadbalance round_robin
          prometheus ${config.lantian.netns.coredns-authoritative.ipv4}:${LT.portStr.Prometheus.CoreDNS}
          dn42 asn asn.lantian.dn42. {
            registry ${dn42Registry}
          }
          dn42 origin origin.asn.lantian.dn42. {
            registry ${dn42Registry}
          }
          dn42 origin6 origin6.asn.lantian.dn42. {
            registry ${dn42Registry}
          }
          ${dn42Apex "asn.lantian.dn42" [
            "ns-anycast.lantian.dn42"
            "ns2.lantian.dn42"
            "ns3.lantian.dn42"
            "ns4.lantian.dn42"
            "ns5.lantian.dn42"
          ]}
        }
      '';
    in
    pkgs.writeText "Corefile" ''
      # Selfhosted Root Zone
      . {
        # Only serve internal networks to avoid being part of DNS amplification attack
        acl {
          allow net ${builtins.concatStringsSep " " LT.constants.reserved.IPv4}
          allow net ${builtins.concatStringsSep " " LT.constants.reserved.IPv6}
          drop
        }
        any
        bufsize 1232
        loadbalance round_robin
        forward . 127.0.0.1:${LT.portStr.DNSLocal}
        ${dnssec null}
      }

      # DN42 Lan Tian Authoritatives
      ${forwardZone "lantian.dn42" "Klantian.dn42.+013+13904"}
      ${forwardZone "184/29.76.22.172.in-addr.arpa" "K184_29.76.22.172.in-addr.arpa.+013+41695"}
      ${forwardZone "96/27.76.22.172.in-addr.arpa" "K96_27.76.22.172.in-addr.arpa.+013+14558"}
      ${forwardZone "d.a.7.6.c.d.9.f.c.b.d.f.ip6.arpa" "Kd.a.7.6.c.d.9.f.c.b.d.f.ip6.arpa.+013+39604"}
      ${forwardZone "7.4.5.2.4.2.4.0.tel.dn42" "K7.4.5.2.4.2.4.0.tel.dn42.+013+12192"}

      # DN42 Authoritative from the local registry
      ${dn42Zone "forward" "dn42"}
      ${dn42Zone "ipv4-reverse" "10.in-addr.arpa"}
      ${dn42Zone "ipv4-reverse" "20.172.in-addr.arpa"}
      ${dn42Zone "ipv4-reverse" "21.172.in-addr.arpa"}
      ${dn42Zone "ipv4-reverse" "22.172.in-addr.arpa"}
      ${dn42Zone "ipv4-reverse" "23.172.in-addr.arpa"}
      ${dn42Zone "ipv4-reverse" "31.172.in-addr.arpa"}
      ${dn42Zone "ipv6-reverse" "d.f.ip6.arpa"}
      ${dn42Zone "telephony" "tel.dn42"}
      ${dn42AsnZone}

      # NeoNetwork Authoritative
      ${forwardZone "neo" null}
      ${forwardZone "127.10.in-addr.arpa" null}

      # LTNET Active Directory
      ${forwardZone "ad.lantian.pub" null}

      # NeoNetwork Lan Tian Authoritative
      ${forwardZone "lantian.neo" "Klantian.neo.+013+42520"}
      ${forwardZone "asn.lantian.neo" null}
      ${forwardZone "10.127.10.in-addr.arpa" "K10.127.10.in-addr.arpa.+013+09857"}
      ${forwardZone "0.1.0.0.7.2.1.0.0.1.d.f.ip6.arpa" "K0.1.0.0.7.2.1.0.0.1.d.f.ip6.arpa.+013+63734"}

      # LTNET Public Facing Addressing
      ${forwardZone "asn.lantian.pub" "Kasn.lantian.pub.+013+65412"}

      # LTNET Authoritative
      ${forwardZone "18.198.in-addr.arpa" null}
      ${forwardZone "19.198.in-addr.arpa" null}

      # OpenNIC Authoritative
      ${forwardZone "opennic.glue" null}
      ${forwardZone "dns.opennic.glue" null}
      ${forwardZone "bbs" null}
      ${forwardZone "chan" null}
      ${forwardZone "cyb" null}
      ${forwardZone "dyn" null}
      ${forwardZone "epic" null}
      ${forwardZone "fur" null}
      ${forwardZone "geek" null}
      ${forwardZone "gopher" null}
      ${forwardZone "indy" null}
      ${forwardZone "libre" null}
      ${forwardZone "null" null}
      ${forwardZone "o" null}
      ${forwardZone "oss" null}
      ${forwardZone "oz" null}
      ${forwardZone "parody" null}
      ${forwardZone "pirate" null}

      # Lan Tian Mobile VoLTE
      ${forwardZone "mnc001.mcc001.3gppnetwork.org" null}
      ${forwardZone "mnc010.mcc315.3gppnetwork.org" null}
      ${forwardZone "mnc999.mcc999.3gppnetwork.org" null}

      # Meshname
      meshname {
        prometheus ${config.lantian.netns.coredns-authoritative.ipv4}:${LT.portStr.Prometheus.CoreDNS}
        meshname
      }

      meship {
        prometheus ${config.lantian.netns.coredns-authoritative.ipv4}:${LT.portStr.Prometheus.CoreDNS}
        meship
      }
    '';

in
lib.mkIf (!(LT.this.hasTag LT.tags.low-ram)) {
  sops.secrets = lib.genAttrs dnssecKeyNames (n: {
    sopsFile = LT.secret "common/dnssec.yaml";
    key = "dnssec/${n}";
  });

  lantian.netns.coredns-authoritative = {
    ipSuffix = "54";
    announcedIPv4 = [
      "172.22.76.109"
      "198.19.0.254"
      "10.127.10.254"
    ];
    announcedIPv6 = [
      "fdbc:f9dc:67ad:2547::54"
      "fd10:127:10:2547::54"
    ];
    birdBindTo = [ "coredns-authoritative.service" ];
  };

  lantian.firewall.zones = {
    NETNS_COREDNS_AUTHORITATIVE.forwardTo = [
      "DN42"
      "WAN"
      "LTNET"
    ];
    DN42.forwardTo = [ "NETNS_COREDNS_AUTHORITATIVE" ];
    LAN.forwardTo = [ "NETNS_COREDNS_AUTHORITATIVE" ];
    LTNET = {
      forwardTo = [ "NETNS_COREDNS_AUTHORITATIVE" ];
      tcpPorts."${LT.portStr.Prometheus.KnotExporter}".type = "local";
    };
  };

  lantian.firewall.presets.dns-redirect = {
    enable = lib.mkIf config.lantian.netns.coredns-authoritative.enable true;
    netns = "coredns-authoritative";
  };

  services.knot =
    let
      mkDn42Zone = name: {
        domain = name;
        storage = "/var/cache/zones/";
        file = "${name}.zone";
        refresh-min-interval = "1m";
        refresh-max-interval = "1d";
        master = "dn42";
        acl = [
          "dn42_notify"
          "allow_transfer"
        ];
      };
      mkOpennicZone = name: {
        domain = name;
        storage = "/var/cache/zones/";
        file = "${if name == "." then "root" else name}.zone";
        refresh-min-interval = "1h";
        refresh-max-interval = "1d";
        master = "opennic";
        acl = [
          "opennic_notify"
          "allow_transfer"
        ];
      };
      mkLtnetAdZone = name: {
        domain = name;
        storage = "/var/cache/zones/";
        file = "${if name == "." then "root" else name}.zone";
        refresh-min-interval = "1h";
        refresh-max-interval = "1d";
        master = "ltnet_ad";
        acl = [
          "ltnet_ad_notify"
          "allow_transfer"
        ];
      };
      mkLocalZone = domain: path: {
        inherit domain;
        file = "${builtins.baseNameOf path}.zone";
        storage = "/nix/sync-servers/${builtins.dirOf path}";
      };
    in
    {
      enable = true;
      checkConfig = false;
      settings = {
        server = {
          listen = [
            "127.0.0.1@${LT.portStr.DNSLocal}"
            "::1@${LT.portStr.DNSLocal}"
          ];
          identity = "lantian";
          version = "2.3.3";
          nsid = "lantian";
          edns-client-subnet = true;
          answer-rotation = true;
        };

        log = [
          {
            target = "stdout";
            server = "warning";
            control = "warning";
            zone = "info";
            quic = "warning";
          }
        ];

        remote = [
          {
            id = "dn42";
            via = [
              config.lantian.netns.coredns-authoritative.ipv4
              config.lantian.netns.coredns-authoritative.ipv6
            ];
            address = [
              "fd42:180:3de0:30::1@${LT.portStr.DNS}"
              "fd42:180:3de0:10:5054:ff:fe87:ea39@${LT.portStr.DNS}"
            ];
          }
          {
            id = "opennic";
            via = [
              config.lantian.netns.coredns-authoritative.ipv4
              config.lantian.netns.coredns-authoritative.ipv6
            ];
            address = [
              "161.97.219.84@${LT.portStr.DNS}"
              "94.103.153.176@${LT.portStr.DNS}"
              "178.63.116.152@${LT.portStr.DNS}"
              "188.226.146.136@${LT.portStr.DNS}"
              "144.76.103.143@${LT.portStr.DNS}"
              "2001:470:4212:10:0:100:53:10@${LT.portStr.DNS}"
              "2a02:990:219:1:ba:1337:cafe:3@${LT.portStr.DNS}"
              "2a01:4f8:141:4281::999@${LT.portStr.DNS}"
              "2a03:b0c0:0:1010::13f:6001@${LT.portStr.DNS}"
              "2a01:4f8:192:43a5::2@${LT.portStr.DNS}"
            ];
          }
          {
            id = "ltnet_ad";
            via = [
              config.lantian.netns.coredns-authoritative.ipv4
              config.lantian.netns.coredns-authoritative.ipv6
            ];
            address = [
              "198.18.0.202@${LT.portStr.DNS}"
              "fdbc:f9dc:67ad::202@${LT.portStr.DNS}"
            ];
          }
        ];

        acl = [
          {
            id = "dn42_notify";
            action = "notify";
            address = [
              "fd42:180:3de0:30::1"
              "fd42:180:3de0:10:5054:ff:fe87:ea39"
            ];
          }
          {
            id = "opennic_notify";
            action = "notify";
            address = [
              "161.97.219.84"
              "94.103.153.176"
              "178.63.116.152"
              "188.226.146.136"
              "144.76.103.143"
              "2001:470:4212:10:0:100:53:10"
              "2a02:990:219:1:ba:1337:cafe:3"
              "2a01:4f8:141:4281::999"
              "2a03:b0c0:0:1010::13f:6001"
              "2a01:4f8:192:43a5::2"
            ];
          }
          {
            id = "ltnet_ad_notify";
            action = "notify";
            address = [
              "198.18.0.202"
              "fdbc:f9dc:67ad::202"
            ];
          }
          {
            id = "allow_transfer";
            action = "transfer";
            address = [
              "0.0.0.0/0"
              "::/0"
            ];
          }
        ];

        zone =
          (map mkDn42Zone LT.constants.zones.DN42)
          ++ (map mkOpennicZone ([ "." ] ++ LT.constants.zones.OpenNIC))
          ++ (map mkLtnetAdZone [
            "ad.lantian.pub"
            "_msdcs.ad.lantian.pub"
          ])
          ++ (map (z: mkLocalZone z.domain z.path) [
            {
              domain = "lantian.dn42";
              path = "ltnet-zones/lantian.dn42";
            }
            {
              domain = "asn.lantian.dn42";
              path = "ltnet-scripts/zones/asn.lantian.dn42";
            }
            {
              domain = "184/29.76.22.172.in-addr.arpa";
              path = "ltnet-zones/184_29.76.22.172.in-addr.arpa";
            }
            {
              domain = "96/27.76.22.172.in-addr.arpa";
              path = "ltnet-zones/96_27.76.22.172.in-addr.arpa";
            }
            {
              domain = "d.a.7.6.c.d.9.f.c.b.d.f.ip6.arpa";
              path = "ltnet-zones/d.a.7.6.c.d.9.f.c.b.d.f.ip6.arpa";
            }
            {
              domain = "7.4.5.2.4.2.4.0.tel.dn42";
              path = "ltnet-zones/7.4.5.2.4.2.4.0.tel.dn42";
            }
            {
              domain = "tel.dn42";
              path = "ltnet-scripts/zones/tel.dn42";
            }
            {
              domain = "lantian.neo";
              path = "ltnet-zones/lantian.neo";
            }
            {
              domain = "asn.lantian.neo";
              path = "ltnet-scripts/zones/asn.lantian.neo";
            }
            {
              domain = "10.127.10.in-addr.arpa";
              path = "ltnet-zones/10.127.10.in-addr.arpa";
            }
            {
              domain = "0.1.0.0.7.2.1.0.0.1.d.f.ip6.arpa";
              path = "ltnet-zones/0.1.0.0.7.2.1.0.0.1.d.f.ip6.arpa";
            }
            {
              domain = "asn.lantian.pub";
              path = "ltnet-scripts/zones/asn.lantian.pub";
            }
            {
              domain = "18.198.in-addr.arpa";
              path = "ltnet-zones/18.198.in-addr.arpa";
            }
            {
              domain = "19.198.in-addr.arpa";
              path = "ltnet-zones/19.198.in-addr.arpa";
            }
            {
              domain = "neo";
              path = "ltnet-scripts/zones/neo";
            }
            {
              domain = "127.10.in-addr.arpa";
              path = "ltnet-scripts/zones/127.10.in-addr.arpa";
            }
            {
              domain = "mnc001.mcc001.3gppnetwork.org";
              path = "ltnet-zones/mnc001.mcc001.3gppnetwork.org";
            }
            {
              domain = "mnc010.mcc315.3gppnetwork.org";
              path = "ltnet-zones/mnc010.mcc315.3gppnetwork.org";
            }
            {
              domain = "mnc999.mcc999.3gppnetwork.org";
              path = "ltnet-zones/mnc999.mcc999.3gppnetwork.org";
            }
          ]);
      };
    };

  services.prometheus.exporters.knot = {
    enable = true;
    port = LT.port.Prometheus.KnotExporter;
    listenAddress = LT.this.ltnet.IPv4;
  };

  systemd.services."prometheus-knot-exporter".serviceConfig = {
    # The Go exporter uses milliseconds; the NixOS timeout option is in seconds.
    ExecStart =
      let
        cfg = config.services.prometheus.exporters.knot;
      in
      lib.mkForce ''
        ${lib.getExe pkgs.nur-xddxdd.prometheus-knot-exporter-go} \
          --web-listen-addr ${cfg.listenAddress} \
          --web-listen-port ${toString cfg.port} \
          --knot-socket-path ${cfg.knotSocketPath} \
          --knot-socket-timeout ${toString (cfg.knotSocketTimeout * 1000)} \
          ${lib.concatStringsSep " \\\n  " cfg.extraFlags}
      '';
    RestartSec = "5s";
    ProcSubset = "all";
    ProtectProc = "default";
    # Queries knot control socket
    BindReadOnlyPaths = [ "/run/knot" ];
  };
  lantian.harden.prometheus-knot-exporter = {
    enable = true;
    enableTripwire = true;
  };

  systemd.services = {
    coredns-authoritative = netns.bind {
      description = "Coredns for authoritative zones";
      after = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        LimitNPROC = 512;
        LimitNOFILE = 1048576;
        MemoryMax = "256M";
        MemorySwapMax = "64M";

        # Render the Corefile template: it references $CREDENTIALS_DIRECTORY,
        # which systemd exposes only at unit runtime. coredns reads the
        # rendered static copy instead.
        ExecStartPre = "${lib.getExe pkgs.bash} -c \"${lib.getExe pkgs.envsubst} < ${corednsConfig} > /run/coredns-authoritative/Corefile\"";
        ExecStart = "${lib.getExe pkgs.nur-xddxdd.lantianCustomized.coredns} -conf=/run/coredns-authoritative/Corefile";
        LoadCredential = map (n: "${n}:${config.sops.secrets."${n}".path}") dnssecKeyNames;
        RuntimeDirectory = "coredns-authoritative";
        ExecReload = "${lib.getExe' pkgs.coreutils "kill"} -SIGUSR1 $MAINPID";
        Restart = "on-failure";
        RestartSec = "5s";

        User = "coredns";
        Group = "coredns";
        AmbientCapabilities = [ "CAP_NET_BIND_SERVICE" ];
        CapabilityBoundingSet = [ "CAP_NET_BIND_SERVICE" ];
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
          "AF_UNIX"
          "AF_NETLINK"
        ];
        # Joins host-owned network namespace via NetworkNamespacePath
        PrivateUsers = false;
        # The dn42 plugin reads the registry at query time
        BindReadOnlyPaths = [
          "/run/netns"
          "/nix/sync-servers/ltnet-registry/dn42"
        ];
      };
    };

    knot = netns.bind {
      serviceConfig = {
        RestartSec = "5s";
        PrivateMounts = true;
        SystemCallErrorNumber = "EPERM";
        # Binds privileged port, reads /run/knot control socket;
        # chroot's tmpfs root is ephemeral, so bind host state dirs through
        PrivateUsers = false;
        BindPaths = [
          "/run/knot"
          "/var/lib/knot"
          "/var/cache/zones"
          "/nix/sync-servers/ltnet-scripts"
          "/nix/sync-servers/ltnet-zones"
        ];
      };
    };
  };
  lantian.harden.coredns-authoritative = {
    enable = true;
    enableTripwire = true;
  };
  lantian.harden.knot = {
    enable = true;
    enableTripwire = true;
  };

  users.users.coredns = {
    group = "coredns";
    isSystemUser = true;
  };
  users.groups.coredns = { };
}
