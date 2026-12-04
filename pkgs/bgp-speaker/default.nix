{ rustPlatform }:
rustPlatform.buildRustPackage {
  pname = "bgp-speaker";
  version = "0.1.0";
  src = ./.;
  cargoLock.lockFile = ./Cargo.lock;

  env.RUSTC_BOOTSTRAP = 1;
  env.RUSTFLAGS = "-Zlocation-detail=none -Zfmt-debug=none";
  stripAllList = [ "bin" ];

  meta = {
    description = "Originate-only BGP speaker for namespace host routes";
    mainProgram = "bgp-speaker";
  };
}
