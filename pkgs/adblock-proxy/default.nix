{
  rustPlatform,
}:
rustPlatform.buildRustPackage {
  pname = "adblock-proxy";
  version = "0.1.0";
  src = ./.;
  stripAllList = [ "bin" ];

  cargoLock.lockFile = ./Cargo.lock;

  env.RUSTC_BOOTSTRAP = 1;
  env.RUSTFLAGS = "-Zlocation-detail=none -Zfmt-debug=none";

  meta = {
    description = "HTTP proxy blocking ad domains via configurable filters";
    mainProgram = "adblock-proxy";
  };
}
