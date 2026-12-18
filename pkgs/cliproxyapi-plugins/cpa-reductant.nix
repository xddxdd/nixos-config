{
  lib,
  stdenv,
  buildGoModule,
  fetchFromGitHub,
  applyPatches,
}:
let
  src = fetchFromGitHub {
    owner = "Moraxyc";
    repo = "cpa-reductant";
    rev = "067e6f90c02f3b4939cc2b9e2a8bbd354dbc9f1e";
    hash = "sha256-2pT//RfTwS7CjGYwYoPSE5JKjwZICCVgKFLFc+O4XbY=";
  };

  patchedSrc = applyPatches {
    name = "cpa-reductant-patched";
    inherit src;
    patches = [ ../../patches/cpa-reductant-native-interceptors.patch ];
  };

  magpie = applyPatches {
    name = "magpie-patched";
    src = fetchFromGitHub {
      owner = "yetone";
      repo = "magpie";
      rev = "46f0cd31aa83440aaa0ca9f3cd50f7044b7745ec";
      hash = "sha256-l0XVcg/EdUYv6ButoGXadjdPIfkMwMyKXo36KRrATD0=";
    };
    patches = [
      "${src}/patches/magpie/0001-expose-redact.patch"
      "${src}/patches/magpie/0002-expose-guard.patch"
      "${src}/patches/magpie/0003-expose-imgmask.patch"
    ];
  };
in
buildGoModule (finalAttrs: {
  pname = "cpa-reductant";
  version = "0.1.11";

  src = patchedSrc;

  vendorHash = "sha256-vaq5gOncPxz5UeONDv5p5rqGfw9USiZHs6lb27RiFus=";
  proxyVendor = true;

  postPatch = ''
    mkdir -p .cache
    ln -s ${magpie} .cache/magpie
  '';

  env.CGO_ENABLED = "1";

  buildPhase = ''
    runHook preBuild
    go build -buildvcs=false -buildmode=c-shared \
      -ldflags "-s -w -X github.com/moraxyc/cpa-reductant/internal/config.Version=${finalAttrs.version}" \
      -o cpa-reductant${stdenv.hostPlatform.extensions.sharedLibrary} ./cmd/plugin
    runHook postBuild
  '';

  checkPhase = ''
    runHook preCheck
    export GOFLAGS=''${GOFLAGS//-trimpath/}
    go test -race -v ./internal/...
    runHook postCheck
  '';

  installPhase = ''
    runHook preInstall
    target="$out/lib/cliproxyapi/plugins/${stdenv.hostPlatform.go.GOOS}/${stdenv.hostPlatform.go.GOARCH}"
    install -Dm755 cpa-reductant${stdenv.hostPlatform.extensions.sharedLibrary} "$target/cpa-reductant${stdenv.hostPlatform.extensions.sharedLibrary}"
    install -Dm644 cpa-reductant.h "$out/include/cpa-reductant.h"
    runHook postInstall
  '';

  meta = {
    description = "CLIProxyAPI reversible redaction plugin powered by Magpie";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
  };
})
