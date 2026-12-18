{
  stdenv,
  buildGoModule,
  fetchFromGitHub,
}:
buildGoModule (finalAttrs: {
  pname = "model-router";
  version = "0.7.0";

  src = fetchFromGitHub {
    owner = "markhuangai";
    repo = "cpa-plugin-model-router";
    rev = "14d0567446bfb856f87f2cb7c84d3e949eb38281";
    hash = "sha256-301yjBm99RZO4i3NLIaadV+B7c5GVEsaoVBsIh308Ko=";
  };

  vendorHash = "sha256-mJZxVau2RIY2nomDnW/LuP1E53ZOrlZalkcUhDmF99E=";
  proxyVendor = true;
  doCheck = false;

  env.CGO_ENABLED = "1";

  buildPhase = ''
    runHook preBuild
    go build -buildvcs=false -buildmode=c-shared \
      -ldflags "-s -w -X main.pluginVersion=0.7.0" \
      -o model-router${stdenv.hostPlatform.extensions.sharedLibrary} .
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    target="$out/lib/cliproxyapi/plugins/${stdenv.hostPlatform.go.GOOS}/${stdenv.hostPlatform.go.GOARCH}"
    install -Dm755 model-router${stdenv.hostPlatform.extensions.sharedLibrary} "$target/model-router${stdenv.hostPlatform.extensions.sharedLibrary}"
    runHook postInstall
  '';
})
