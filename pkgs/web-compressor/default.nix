{
  lib,
  rustPlatform,
  cmake,
  pkg-config,
  zlib-ng,
  zstd,
}:
rustPlatform.buildRustPackage {
  pname = "web-compressor";
  version = "0.1.0";
  src = ./.;

  cargoLock.lockFile = ./Cargo.lock;

  env.RUSTC_BOOTSTRAP = 1;
  env.RUSTFLAGS = "-Zlocation-detail=none -Zfmt-debug=none";

  nativeBuildInputs = [
    cmake
    pkg-config
  ];
  buildInputs = [
    zlib-ng
    zstd
  ];

  meta = {
    description = "Pre-compress static web assets with Gzip, Brotli and Zstd";
    license = lib.licenses.unlicense;
    mainProgram = "web-compressor";
  };
}
