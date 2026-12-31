{ inputs, ... }:
final: prev: {
  adblock-proxy = final.pkgsStatic.callPackage ../pkgs/adblock-proxy { };
  asrock-fan-control = final.callPackage ../pkgs/asrock-fan-control { };
  asterisk-never-gonna = final.callPackage ../pkgs/asterisk-never-gonna { };
  base-commands = final.callPackage ../pkgs/base-commands { };
  bgp-speaker = final.pkgsStatic.callPackage ../pkgs/bgp-speaker { };
  cliproxyapi-plugins = final.callPackage ../pkgs/cliproxyapi-plugins { };
  # crychic's overlay re-vendors glycin-loaders with an image-webp 0.2.5 patch and the
  # cargo hash of the 2.2.3 tree; nixpkgs now ships 2.2.6, where the patch is a no-op
  # and that hash no longer matches the vendored crates.  Use nixpkgs' package until
  # crychic drops the override (its own comment says to drop it once nixpkgs has
  # image-webp >= 0.2.5).
  crychic = inputs.crychic.packages."${prev.stdenv.hostPlatform.system}".crychic.override {
    inherit (prev) glycin-loaders;
  };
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
  # nixpkgs PR #598316 (2026-12-28) made `llvm-mingw` a required argument of wine's
  # base.nix; nix-gaming's wine builder does not pass it yet, and the argument cannot
  # be filled from outside.  Rebuild the package with a scope that carries it;
  # `llvmSupport` is false on x86_64, so the attribute is never forced.
  wine-tkg =
    let
      ng = inputs.nix-gaming;
      rawPkgs = inputs.nixpkgs.legacyPackages.${prev.stdenv.hostPlatform.system};
      ngPkgs = rawPkgs.extend (
        _: _: {
          llvm-mingw = rawPkgs.callPackage (
            inputs.nixpkgs + "/pkgs/applications/emulators/wine/llvm-mingw.nix"
          ) { };
        }
      );
      pins = builtins.mapAttrs (_: p: p { pkgs = rawPkgs; }) (import (ng + "/npins") { });
    in
    (ngPkgs.callPackage (ng + "/pkgs/wine") {
      self = ng;
      inherit pins;
      pkgs = ngPkgs;
      build = "full";
      supportFlags = (import (ng + "/pkgs/wine/supportFlags.nix")).full;
    }).wine-tkg;
}
