{
  lib,
  stdenv,
  callPackage,
  runCommand,
}:
let
  goos = stdenv.hostPlatform.go.GOOS;
  goarch = stdenv.hostPlatform.go.GOARCH;
  ext = stdenv.hostPlatform.extensions.sharedLibrary;

  plugins = [
    (callPackage ./codex-auto-reset.nix { })
    (callPackage ./cpa-codex-candy-eval.nix { })
    (callPackage ./cpa-usage-stats.nix { })
    (callPackage ./model-router.nix { })
    (callPackage ./cpa-reductant.nix { })
  ];
in
runCommand "cliproxyapi-plugins" { } ''
  mkdir -p "$out"
  ${lib.concatMapStrings (plugin: ''
    install -Dm755 "${plugin}/lib/cliproxyapi/plugins/${goos}/${goarch}/${plugin.pname}${ext}" \
      "$out/${plugin.pname}-v${plugin.version}${ext}"
  '') plugins}
''
