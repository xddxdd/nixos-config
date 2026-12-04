{
  rustPlatform,
  src,
  version,
}:
rustPlatform.buildRustPackage {
  pname = "scam-dn42-miner";
  inherit version src;

  env.RUSTC_BOOTSTRAP = 1;
  env.RUSTFLAGS = "-Zlocation-detail=none -Zfmt-debug=none";
  cargoHash = "sha256-+JuKI7/bEAx6gNCPwbarH9LRAHkq6Ox057CXu235P3Q=";
  meta.mainProgram = "scummybank-miner";
}
