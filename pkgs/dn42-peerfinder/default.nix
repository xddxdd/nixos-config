{ rustPlatform }:
rustPlatform.buildRustPackage {
  pname = "dn42-peerfinder";
  version = "1.2.0";
  src = ./.;
  stripAllList = [ "bin" ];

  cargoLock.lockFile = ./Cargo.lock;

  env.RUSTC_BOOTSTRAP = 1;
  env.RUSTFLAGS = "-Zlocation-detail=none -Zfmt-debug=none";

  meta.mainProgram = "dn42-peerfinder";
}
