{
  stdenv,
  buildGoModule,
  fetchFromGitHub,
}:
buildGoModule (finalAttrs: {
  pname = "codex-auto-reset";
  version = "0.1.14";

  src = fetchFromGitHub {
    owner = "JefferyZhang2019";
    repo = "cpa-plugin-codex-auto-reset";
    rev = "a26b99522261ed588c053c005e35dde34ee4097f";
    hash = "sha256-luRSJBaonQc24Y4pUeAcdLFvMOg9SBeKLqjz9NI6zuM=";
  };

  vendorHash = "sha256-NJCF43DTdFn+cSQ+uOpIrvcgzhVckXolGk77+ZQrvO4=";
  proxyVendor = true;
  doCheck = false;

  env.CGO_ENABLED = "1";

  buildPhase = ''
    runHook preBuild
    go build -buildvcs=false -buildmode=c-shared \
      -ldflags "-s -w -X main.pluginVersion=0.1.14" \
      -o codex-auto-reset${stdenv.hostPlatform.extensions.sharedLibrary} .
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    target="$out/lib/cliproxyapi/plugins/${stdenv.hostPlatform.go.GOOS}/${stdenv.hostPlatform.go.GOARCH}"
    install -Dm755 codex-auto-reset${stdenv.hostPlatform.extensions.sharedLibrary} "$target/codex-auto-reset${stdenv.hostPlatform.extensions.sharedLibrary}"
    runHook postInstall
  '';
})
