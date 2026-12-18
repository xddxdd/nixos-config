{
  stdenv,
  buildGoModule,
  fetchFromGitHub,
}:
buildGoModule (finalAttrs: {
  pname = "cpa-codex-candy-eval";
  version = "0.4.8";

  src = fetchFromGitHub {
    owner = "haowang02";
    repo = "cpa-plugin-codex-candy-eval";
    rev = "33d580559423cb0f2a6cf35bc2f3e0b1b5863416";
    hash = "sha256-iNAx6l6O6ErBgzvDIgSbUz1b4kGTWi2mMhwY2ZH3oHA=";
  };

  vendorHash = "sha256-UTH3uM1dVyuxvVgeFcGga8LZynPJgfKm+KbQ5Hdv14w=";
  proxyVendor = true;
  doCheck = false;

  env.CGO_ENABLED = "1";

  buildPhase = ''
    runHook preBuild
    go build -buildvcs=false -buildmode=c-shared -tags cshared \
      -ldflags "-s -w" \
      -o cpa-codex-candy-eval${stdenv.hostPlatform.extensions.sharedLibrary} ./cmd/cpa-codex-candy-eval
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    target="$out/lib/cliproxyapi/plugins/${stdenv.hostPlatform.go.GOOS}/${stdenv.hostPlatform.go.GOARCH}"
    install -Dm755 cpa-codex-candy-eval${stdenv.hostPlatform.extensions.sharedLibrary} "$target/cpa-codex-candy-eval${stdenv.hostPlatform.extensions.sharedLibrary}"
    runHook postInstall
  '';
})
