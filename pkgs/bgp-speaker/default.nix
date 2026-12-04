{ rustPlatform }:
rustPlatform.buildRustPackage {
  pname = "bgp-speaker";
  version = "0.1.0";
  src = ./.;
  cargoLock.lockFile = ./Cargo.lock;
  stripAllList = [ "bin" ];

  meta = {
    description = "Originate-only BGP speaker for namespace host routes";
    mainProgram = "bgp-speaker";
  };
}
