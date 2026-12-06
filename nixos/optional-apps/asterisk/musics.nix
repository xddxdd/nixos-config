{
  pkgs,
  lib,
  LT,
  ...
}@args:
let
  inherit (pkgs.callPackage ./common.nix args) dialRule prefixZeros;
in
rec {
  destLocalForwardMusic =
    digits:
    let
      randomForwardRule = dialRule "0000" [
        "Set(MUSIC_RANDOM=1)"
        "Goto(dest-music,\${RAND(1,${builtins.toString (builtins.length LT.constants.asteriskMusics)})},1)"
      ];

      individualRules = lib.genList (
        i:
        dialRule (prefixZeros digits (builtins.toString (i + 1))) [
          "Goto(dest-music,${builtins.toString (i + 1)},1)"
        ]
      ) (builtins.length LT.constants.asteriskMusics);
    in
    builtins.concatStringsSep "\n" ([ randomForwardRule ] ++ individualRules);

  # Every track loops until the caller hangs up: MP3Player returns at the end of
  # playback (or on hangup, where the PBX stops before the next priority), so the
  # entry replays itself. 0000 sets MUSIC_RANDOM to make the loop draw a new
  # track each round instead of repeating the same one. The random target is
  # expanded inline: track extensions are digit patterns only, because in an
  # extension pattern the letters X, Z and N are digit classes, so a name like
  # "random" would parse as ra[2-9]dom and never match.
  destMusic = lib.concatStringsSep "\n" (
    lib.imap1 (
      index: value:
      dialRule (builtins.toString index) [
        "Answer()"
        "MP3Player(/var/lib/asterisk-music/${lib.escape [ ";" ] value})"
        "GotoIf($[\"\${MUSIC_RANDOM}\" = \"1\"]?dest-music,\${RAND(1,${builtins.toString (builtins.length LT.constants.asteriskMusics)})},1)"
        "Goto(dest-music,${builtins.toString index},1)"
      ]
    ) LT.constants.asteriskMusics
  );

  destMusicDialPlan = lib.mergeAttrsList (
    lib.imap1 (index: value: {
      "${prefixZeros 4 (builtins.toString index)}" = "Music playback: \"${value}\"";
    }) LT.constants.asteriskMusics
  );
}
