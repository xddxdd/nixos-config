{ inputs, ... }:
final: prev: {
  adblock-proxy = final.pkgsStatic.callPackage ../pkgs/adblock-proxy { };
  asrock-fan-control = final.callPackage ../pkgs/asrock-fan-control { };
  asterisk-never-gonna = final.callPackage ../pkgs/asterisk-never-gonna { };
  base-commands = final.callPackage ../pkgs/base-commands { };
  bgp-speaker = final.pkgsStatic.callPackage ../pkgs/bgp-speaker { };
  cliproxyapi-plugins = final.callPackage ../pkgs/cliproxyapi-plugins { };
  crychic = inputs.crychic.packages."${prev.stdenv.hostPlatform.system}".crychic;
  dn42-peerfinder = final.pkgsStatic.callPackage ../pkgs/dn42-peerfinder { };
  fastpit = final.pkgsStatic.callPackage ../pkgs/fastpit { };
  firefox-runtime-patch = final.callPackage ../pkgs/firefox-runtime-patch { };
  hp-keyboard-backlight = final.pkgsStatic.callPackage ../pkgs/hp-keyboard-backlight { };
  lantian-secrets = final.callPackage ../pkgs/lantian-secrets { };
  markdown-apa7th-docx =
    inputs.markdown-apa7th-docx.packages."${prev.stdenv.hostPlatform.system}".default;
  niets = inputs.niets.packages."${prev.stdenv.hostPlatform.system}".niets;
  nix-tree-rs = inputs.nix-tree-rs.packages."${prev.stdenv.hostPlatform.system}".default;
  picoforge = inputs.picoforge.packages."${prev.stdenv.hostPlatform.system}".picoforge;
  port-audit = final.pkgsStatic.callPackage ../pkgs/port-audit { };
  sakura-share = final.pkgsStatic.callPackage ../pkgs/sakura-share { };
  skip-silence = final.pkgsStatic.callPackage ../pkgs/skip-silence { };
  smfc = final.pkgsStatic.callPackage ../pkgs/smfc { };
  web-compressor = final.callPackage ../pkgs/web-compressor { };
  wine-tkg = inputs.nix-gaming.packages."${prev.stdenv.hostPlatform.system}".wine-tkg;
}
