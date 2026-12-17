_: {
  stylix = {
    opacity.terminal = 0.75;
    targets = {
      firefox = {
        colorTheme.enable = true;
        profileNames = [ "lantian" ];
      };
      librewolf = {
        colorTheme.enable = true;
        profileNames = [ "lantian" ];
      };
      # The stylix fork still uses the removed nixcord options.
      nixcord.enable = false;
      # nixpkgs renamed the Home Manager river options to river-classic.
      river.enable = false;
      # The stylix fork still ships a wayprompt target; nixpkgs dropped the
      # package and Home Manager asserts on definitions of removed options.
      wayprompt.enable = false;
    };
  };

  home.pointerCursor = {
    # Tidy home folder
    enable = true;
    dotIcons.enable = false;
  };
}
