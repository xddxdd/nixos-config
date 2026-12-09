{
  pkgs,
  lib,
  config,
  inputs,
  ...
}:
let
  installRandomStarRailGrubTheme = pkgs.writeShellApplication {
    name = "install-random-star-rail-grub-theme";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      shopt -s nullglob
      themes=(${inputs.honkai-railway-grub-theme}/assets/themes/*_cn)
      THEME=$(shuf -n1 -e "''${themes[@]}")
      THEME_NAME=$(basename "$THEME")
      echo "Randomly selected theme $THEME_NAME"
      if [ -d "/boot/theme" ]; then
        cp -r "$THEME"/. /boot/theme/
        cp "$THEME/background.png" /boot/background.png
        echo "Install complete"
      else
        echo "/boot/theme not found, not installing theme"
      fi
    '';
  };
in
{
  boot.loader.grub.extraInstallCommands = ''
    ${lib.getExe installRandomStarRailGrubTheme}
  '';

  honkai-railway-grub-theme = {
    enable = true;
    theme = "Evernight_cn";
  };
  stylix.targets.grub.enable = lib.mkForce false;
  systemd.services.install-random-star-rail-grub-theme = {
    description = "Install Random Star Rail Grub Theme";
    after = [ "boot.mount" ];
    requires = [ "boot.mount" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      ExecStart = lib.getExe installRandomStarRailGrubTheme;
      Type = "oneshot";
    };
  };

  systemd.services.systemd-sysctl.serviceConfig = {
    ExecStart = [
      ""
      "/bin/sh -c \"${config.systemd.package}/lib/systemd/systemd-sysctl; exit 0\""
    ];
  };
}
