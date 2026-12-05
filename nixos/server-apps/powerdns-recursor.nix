{
  pkgs,
  lib,
  LT,
  config,
  ...
}:
let
  netns = config.lantian.netns.powerdns-recursor;

  forwardZones =
    let
      localAuthoritative = [
        "198.19.0.254"
        "fdbc:f9dc:67ad:2547::54"
      ];

      # RD=1 so coredns can fall over to the recursive anycast resolvers when
      # knot's slaved dn42 zone is unloaded; those refuse RD=0 queries.
      dn42 = builtins.map (k: {
        zone = k;
        recurse = true;
        forwarders = localAuthoritative ++ [
          "172.20.0.53"
          "172.23.0.53"
        ];
      }) LT.constants.zones.DN42;

      # NeoNetwork is covered by fwd-dn42-interconnect
      others = builtins.map (k: {
        zone = k;
        forwarders = localAuthoritative;
      }) (with LT.constants.zones; (OpenNIC ++ CRXN ++ Meshname ++ Ltnet));

      emercoin = builtins.map (k: {
        zone = k;
        forwarders = [
          "185.122.58.37"
          "2a06:8ec0:3::1:2c4e"
          "172.106.88.242"
          "2602:ffc5:30::1:5c47"
        ];
      }) LT.constants.zones.Emercoin;

      hack = [
        {
          zone = "hack";
          forwarders = [ "172.31.0.5" ];
        }
      ];
    in
    dn42 ++ others ++ emercoin ++ hack;

  forwardZonesRecurse =
    let
      azurePrivateDNS = [
        {
          zone = "database.azure.com";
          forwarders = [ "168.63.129.16" ];
        }
      ];
      all = [
        {
          zone = ".";
          forwarders = [
            "8.8.8.8"
            "2001:4860:4860::8888"
          ];
        }
      ];
    in
    azurePrivateDNS ++ all;
in
lib.mkIf (!(LT.this.hasTag LT.tags.low-ram)) {
  networking.nameservers = lib.mkBefore [ "198.19.0.253" ];

  lantian.netns.powerdns-recursor = {
    ipSuffix = "53";
    inherit (config.services.pdns-recursor) enable;
    announcedIPv4 = [
      "172.22.76.110"
      "198.19.0.253"
      "10.127.10.253"
    ];
    announcedIPv6 = [
      "fdbc:f9dc:67ad:2547::53"
      "fd10:127:10:2547::53"
    ];
    birdBindTo = [ "pdns-recursor.service" ];
  };

  lantian.firewall.zones = {
    NETNS_POWERDNS_RECURSOR.forwardTo = [
      "DN42"
      "WAN"
      "LTNET"
      "NETNS_COREDNS_AUTHORITATIVE"
    ];
    DN42.forwardTo = [ "NETNS_POWERDNS_RECURSOR" ];
    LAN.forwardTo = [ "NETNS_POWERDNS_RECURSOR" ];
    LTNET.forwardTo = [ "NETNS_POWERDNS_RECURSOR" ];
  };

  services.pdns-recursor = {
    enable = true;
    dns.address = [
      "0.0.0.0"
      "::"
    ];
    dns.allowFrom = [
      "0.0.0.0/0"
      "::/0"
    ];
    luaConfig =
      let
        ntaRecords = lib.concatMapStringsSep "\n" (n: "addNTA(\"${n}\")") LT.constants.zones.all;
      in
      ''
        rpzFile("${LT.sources.delegacy-rpz.src}")

        ${ntaRecords}

        dofile("/nix/sync-servers/ltnet-scripts/pdns-recursor-conf/fwd-dn42-interconnect.lua")
      '';
    serveRFC1918 = false;
    settings = {
      incoming = {
        reuseport = true;
        tcp_fast_open = 128;
      };
      recursor = {
        any_to_tcp = true;
        qname_minimization = false;
        server_id = "${config.networking.hostName}.lantian.pub";
        socket_dir = "/run/pdns-recursor";
        forward_zones_file = "/nix/sync-servers/ltnet-scripts/pdns-recursor-conf/fwd-dn42-interconnect.yml";
        forward_zones = forwardZones;
        forward_zones_recurse = forwardZonesRecurse;
      };
      outgoing = {
        dont_query = [ ];
        source_address = [
          config.lantian.netns.powerdns-recursor.ipv4
          config.lantian.netns.powerdns-recursor.ipv6
        ];
      };

      logging.loglevel = 4;

      # # Only enable when debugging!
      # dnssec.log_bogus = true;
      # logging.trace = "fail";
    };
  };

  systemd.services = {
    pdns-recursor = netns.bind {
      serviceConfig = {
        DynamicUser = lib.mkForce false;
        ExecReload = [
          ""
          "${lib.getExe' pkgs.pdns-recursor "rec_control"} --socket-dir=/run/pdns-recursor reload-zones"
        ];
        User = lib.mkForce "pdns-recursor";
        Group = lib.mkForce "pdns-recursor";
        Restart = "always";
        RestartSec = 5;
        AmbientCapabilities = [
          "CAP_NET_BIND_SERVICE"
          "CAP_CHOWN"
        ];
        CapabilityBoundingSet = [
          "CAP_NET_BIND_SERVICE"
          "CAP_CHOWN"
        ];
        MemoryDenyWriteExecute = false;
        ProtectSystem = "full";
        PrivateUsers = false;
        BindReadOnlyPaths = [
          "/etc/static/pdns-recursor:/etc/pdns-recursor"
          "/nix/sync-servers/ltnet-scripts/pdns-recursor-conf"
        ];
        SystemCallFilter = [
          "~@clock @debug @module @mount @raw-io @reboot @swap @cpu-emulation @obsolete"
        ];
      };
    };
  };

  lantian.harden.pdns-recursor.enable = true;
  lantian.harden.pdns-recursor.enableTripwire = true;

  users.users.pdns-recursor = {
    group = "pdns-recursor";
    isSystemUser = true;
  };
  users.groups.pdns-recursor = { };
}
