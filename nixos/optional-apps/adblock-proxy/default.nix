{
  pkgs,
  lib,
  LT,
  ...
}:
let
  filter = pkgs.writeText "adblock-proxy-filter.txt" (builtins.readFile ./filter.txt);
in
{
  systemd.services.adblock-proxy = {
    description = "Ad-filtering HTTP proxy";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      ExecStart = "${lib.getExe pkgs.adblock-proxy} --listen ${LT.constants.localHost.IPv4}:${LT.portStr.AdblockProxy} --upstream https://brd.superproxy.io:44445 --filter ${filter} --remote-filter https://raw.githubusercontent.com/badmojr/1Hosts/master/Xtra/adblock.txt";
      Restart = "always";
      RestartSec = "3";

      User = "adblock-proxy";
      Group = "adblock-proxy";
    };
  };

  lantian.harden.adblock-proxy = {
    enable = true;
    enableTripwire = true;
  };

  users.users.adblock-proxy = {
    group = "adblock-proxy";
    isSystemUser = true;
  };
  users.groups.adblock-proxy = { };
}
