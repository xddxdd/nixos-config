{
  stdenv,
  buildGoModule,
  fetchFromGitHub,
}:
buildGoModule (finalAttrs: {
  pname = "cpa-usage-stats";
  version = "0.11.0";

  src = fetchFromGitHub {
    owner = "tom2almighty";
    repo = "cpa-usage-stats";
    rev = "2cbab5d4b08c3c7cd045acf2d17911893d5caa73";
    hash = "sha256-AEIq1XwSKej26EAGb6xPi7vbE8lUpBJDUxC+EFjXrMg=";
  };

  vendorHash = "sha256-7HOW6DOh5Z4inanr5L+7VC0kct3i1YEAEtEXd4TK/a8=";
  proxyVendor = true;
  doCheck = false;

  env.CGO_ENABLED = "1";

  buildPhase = ''
    runHook preBuild
    go build -buildvcs=false -buildmode=c-shared \
      -ldflags "-s -w -X cpa-usage-stats/internal/plugin.Version=0.11.0" \
      -o cpa-usage-stats${stdenv.hostPlatform.extensions.sharedLibrary} .
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    target="$out/lib/cliproxyapi/plugins/${stdenv.hostPlatform.go.GOOS}/${stdenv.hostPlatform.go.GOARCH}"
    install -Dm755 cpa-usage-stats${stdenv.hostPlatform.extensions.sharedLibrary} "$target/cpa-usage-stats${stdenv.hostPlatform.extensions.sharedLibrary}"
    runHook postInstall
  '';
})
