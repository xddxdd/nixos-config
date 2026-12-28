{
  lib,
  LT,
  osConfig,
  ...
}:
{
  xdg.configFile = LT.gui.autostart (
    (lib.optionals (osConfig.networking.hostName == "lt-hp-omen") [
      # keep-sorted start
      "crychic"
      "discord --start-minimized"
      "materialgram -autostart"
      "steam -silent"
      "thunderbird"
      "zapzap"
      # keep-sorted end
    ])
    ++ [
      # keep-sorted start
      "gcdemu"
      # keep-sorted end
    ]
  );

  home.activation.remove-other-autostart-entries = ''
    find "$HOME/.config/autostart" -maxdepth 1 -type f -name '*.desktop' -delete
  '';
}
