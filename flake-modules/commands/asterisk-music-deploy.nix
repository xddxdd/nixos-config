{
  inputs,
  callPackage,
  lib,
  pkgs,
  rsync,
  ...
}:
let
  constants = callPackage ../../helpers/constants.nix { inherit inputs; };
  inherit (constants) asteriskMusics;
  files = pkgs.writeText "files.txt" (builtins.concatStringsSep "\n" asteriskMusics);
  sources = [
    "/home/lantian/Music/CloudMusic/常听"
    "/home/lantian/Music/CloudMusicArchive/不常听"
  ];
in
''
  TARGET_HOST=$1
  if [ -z "$1" ]; then
    echo "Usage: $0 target-host"
    exit 1
  fi

  for src in ${lib.escapeShellArgs sources}; do
    ${lib.getExe rsync} -avzrP \
      --chmod=Du=rwx,Dg=rx,Do=rx,Fu=rw,Fg=r,Fo=r \
      --files-from=${files} \
      --ignore-missing-args \
      "$src/" \
      ''${TARGET_HOST}.lantian.pub:/var/lib/asterisk-music/
  done
''
