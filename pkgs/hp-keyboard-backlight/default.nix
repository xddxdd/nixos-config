{ rustPlatform }:
rustPlatform.buildRustPackage {
  pname = "hp-keyboard-backlight";
  version = "0.1.0";
  src = ./.;
  stripAllList = [ "bin" ];

  cargoLock = {
    lockFile = ./Cargo.lock;
  };

  env.RUSTC_BOOTSTRAP = 1;
  env.RUSTFLAGS = "-Zlocation-detail=none -Zfmt-debug=none";

  meta.mainProgram = "hp-keyboard-backlight";
}
