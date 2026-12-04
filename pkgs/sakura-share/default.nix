{ rustPlatform }:
rustPlatform.buildRustPackage {
  pname = "sakura-share";
  version = "0.1.0";
  src = ./.;
  stripAllList = [ "bin" ];

  cargoLock.lockFile = ./Cargo.lock;

  env.RUSTC_BOOTSTRAP = 1;
  env.RUSTFLAGS = "-Zlocation-detail=none -Zfmt-debug=none";

  meta.mainProgram = "sakura-share";
}
