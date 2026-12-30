{
  pkgs,
  lib,
  ...
}:
{
  environment.systemPackages = [ pkgs.android-tools ];

  systemd.services.adbd = {
    description = "ADB Daemon";
    wantedBy = [ "multi-user.target" ];
    # adb server resolves its home from $HOME; /root doesn't exist inside
    # the confinement chroot, so redirect it to a runtime dir with the host
    # keyring bound in
    environment.HOME = "/run/adbd-home";
    serviceConfig = {
      Type = "forking";
      User = "root";
      # USB device nodes are needed for phone connectivity
      PrivateDevices = false;
      # adbd needs to open USB/network ADB transport sockets
      RestrictAddressFamilies = [
        "AF_UNIX"
        "AF_INET"
        "AF_INET6"
        "AF_NETLINK"
      ];
      ExecStart = "${lib.getExe' pkgs.android-tools "adb"} start-server";
      ExecStop = "${lib.getExe' pkgs.android-tools "adb"} kill-server";
      Restart = "always";
      RestartSec = 5;
      RuntimeDirectory = "adbd-home";
      BindPaths = [ "/root/.android:/run/adbd-home/.android" ];
    };
  };
  lantian.harden.adbd = {
    enable = true;
    enableTripwire = true;
  };

  users.users.lantian.extraGroups = [ "adbusers" ];

  lantian.preservation.directories = [ "/root/.android" ];
}
