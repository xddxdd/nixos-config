{
  pkgs,
  lib,
  LT,
  config,
  ...
}:
let
  cfg = config.lantian.usque-tun;
in
{
  options.lantian.usque-tun = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = LT.this.hasTag LT.tags.ipv4-only || LT.this.hasTag LT.tags.ipv6-only;
      description = ''
        Run the usque WARP client as a TUN interface. IPv4-only and IPv6-only
        hosts enable it by default and route their missing address family
        through it; other hosts enable it to route selected traffic into the
        tunnel themselves.
      '';
    };
    tunnelIPv4 = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Assign the WARP IPv4 address inside the tunnel. Traffic forwarded
        into the tunnel is masqueraded onto it, so disabling this leaves no
        IPv4 source address to rewrite to.
      '';
    };
    tunnelIPv6 = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Assign the WARP IPv6 address inside the tunnel. WARP carries IPv6
        regardless of the outer transport, so this only affects the inner
        addressing used as a NAT source.
      '';
    };
    defaultRouteIPv4 = lib.mkOption {
      type = lib.types.bool;
      default = LT.this.hasTag LT.tags.ipv6-only;
      description = ''
        Install an IPv4 default route through the tunnel. Off unless the host
        is IPv6-only, so enabling the tunnel elsewhere does not move the
        host's IPv4 traffic into it.
      '';
    };
    defaultRouteIPv6 = lib.mkOption {
      type = lib.types.bool;
      default = LT.this.hasTag LT.tags.ipv4-only;
      description = ''
        Install an IPv6 default route through the tunnel. Off unless the host
        is IPv4-only.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    boot.availableKernelModules = [ "tun" ];

    systemd.services.usque-tun = {
      description = "Usque Tunnel";
      after = [ "network.target" ];
      requires = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];
      path = [ pkgs.iproute2 ];

      preStart = ''
        if [ ! -f config.json ]; then
          ${lib.getExe' pkgs.coreutils "yes"} | ${lib.getExe pkgs.nur-xddxdd.usque} register
        fi
      '';

      # Routes are added as soon as the device exists; nativetun assigns the
      # inner addresses before it connects, so waiting for a specific address
      # would only be reachable when that address family is enabled.
      postStart = ''
        while ! ip link show usque > /dev/null 2>&1; do
          echo "Waiting for Usque to create the TUN device"
          ${lib.getExe' pkgs.coreutils "sleep"} 1
        done
      ''
      + lib.optionalString cfg.defaultRouteIPv4 ''
        ip route replace default dev usque
      ''
      + lib.optionalString cfg.defaultRouteIPv6 ''
        ip -6 route replace default dev usque
      '';

      serviceConfig = {
        Type = "simple";
        Restart = "always";
        RestartSec = "3";
        ExecStart =
          "${lib.getExe pkgs.nur-xddxdd.usque} nativetun --interface-name usque"
          + lib.optionalString (!cfg.tunnelIPv4) " --no-tunnel-ipv4"
          + lib.optionalString (!cfg.tunnelIPv6) " --no-tunnel-ipv6"
          + (lib.optionalString (LT.this.hasTag LT.tags.ipv6-only) " --ipv6");

        User = "usque";
        Group = "usque";

        StateDirectory = "usque-tun";
        WorkingDirectory = "/var/lib/usque-tun";
        # Needs the TUN device
        PrivateDevices = false;
        # Drives the TUN interface via netlink/ioctls
        PrivateUsers = false;
        BindPaths = [ "/var/lib/usque-tun" ];
      };
    };
    lantian.harden.usque-tun = {
      enable = "network";
      enableTripwire = true;
    };

    users.users.usque = {
      group = "usque";
      isSystemUser = true;
    };
    users.groups.usque = { };
  };
}
