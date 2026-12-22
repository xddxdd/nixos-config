{
  config,
  pkgs,
  lib,
  LT,
  ...
}:
let
  cfg = config.lantian.adblockProxyV6;
  filter = pkgs.writeText "adblock-proxy-filter.txt" (builtins.readFile ./filter.txt);
in
{
  options.lantian.adblockProxyV6 = {
    enable = lib.mkEnableOption "IPv6 rotating ad-filtering HTTP proxy";
    ranges = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
    };
    interface = lib.mkOption {
      type = lib.types.str;
      default = "";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.ranges != [ ] && cfg.interface != "";
        message = "lantian.adblockProxyV6 needs ranges and interface";
      }
    ];

    systemd.services.adblock-proxy-v6 = {
      description = "IPv6 rotating ad-filtering HTTP proxy";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];

      serviceConfig = {
        ExecStart = "${lib.getExe pkgs.adblock-proxy} --listen ${LT.constants.localHost.IPv4}:${LT.portStr.AdblockProxyV6} ${
          lib.concatMapStringsSep " " (range: "--ipv6-range ${range}") cfg.ranges
        } --ipv6-interface ${cfg.interface} --filter ${filter} --remote-filter https://raw.githubusercontent.com/badmojr/1Hosts/master/Xtra/adblock.txt";
        Restart = "always";
        RestartSec = "3";

        User = "adblock-proxy-v6";
        Group = "adblock-proxy-v6";

        PrivateUsers = false;
        AmbientCapabilities = [ "CAP_NET_ADMIN" ];
        CapabilityBoundingSet = [ "CAP_NET_ADMIN" ];
        RestrictAddressFamilies = [
          "AF_UNIX"
          "AF_INET"
          "AF_INET6"
          "AF_NETLINK"
        ];
      };
    };

    lantian.harden.adblock-proxy-v6 = {
      enable = true;
      enableTripwire = true;
    };

    users.users.adblock-proxy-v6 = {
      group = "adblock-proxy-v6";
      isSystemUser = true;
    };
    users.groups.adblock-proxy-v6 = { };
  };
}
