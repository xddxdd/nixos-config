{ lib, rustPlatform }:
rustPlatform.buildRustPackage {
  pname = "smfc";
  version = "0.1.0";
  src = ./.;
  stripAllList = [ "bin" ];
  cargoLock.lockFile = ./Cargo.lock;

  env.RUSTC_BOOTSTRAP = 1;
  env.RUSTFLAGS = "-Zlocation-detail=none -Zfmt-debug=none";

  meta = {
    description = "Fail-safe Supermicro IPMI fan controller";
    mainProgram = "smfc";
    platforms = lib.platforms.linux;
  };
}
