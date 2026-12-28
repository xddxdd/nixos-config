{
  self,
  inputs,
  ...
}:
let
  inherit (inputs.nixpkgs) lib;
  LT = import ../helpers {
    inherit lib inputs;
    inherit (inputs) self;
  };
in
{
  perSystem = _: {
    nixpkgs-options =
      let
        permittedInsecurePackages = [
          # keep-sorted start
          "NetworkManager-sstp-gnome-1.3.2"
          "aspnetcore-runtime-6.0.36"
          "aspnetcore-runtime-wrapped-6.0.36"
          "dotnet-sdk-6.0.428"
          "dotnet-sdk-wrapped-6.0.428"
          "elasticsearch-7.17.27"
          "electron-36.9.5"
          "electron-38.8.4"
          "electron-39.8.10"
          "electron-40.10.5"
          "jitsi-meet-1.0.8792"
          "libsoup-2.74.3"
          "mbedtls-2.28.10"
          "mbedtls-3.6.1-unstable-2025-08-11"
          "olm-3.2.16"
          "pnpm-10.29.2"
          "python3.14-python-jose-3.5.0"
          "ventoy-1.1.18"
          # keep-sorted end
        ];
        overlays = [
          # keep-sorted start
          inputs.chinese-fonts-overlay.overlays.default
          inputs.flat-flake.overlays.default
          inputs.llm-agents.overlays.shared-nixpkgs
          inputs.nix-alien.overlays.default
          inputs.nur-xddxdd.overlays.inSubTree
          inputs.nur.overlays.default
          inputs.secrets.overlays.default
          # keep-sorted end
        ]
        ++ (import ../overlays { inherit inputs; });
        settings = {
          android_sdk.accept_license = true;
        };
      in
      {
        pkgs = {
          sourceInput = inputs.nixpkgs;
          patches = LT.ls ../patches/nixpkgs;
          inherit permittedInsecurePackages overlays settings;
        };
        pkgsWithCuda = {
          sourceInput = inputs.nixpkgs;
          patches = LT.ls ../patches/nixpkgs;
          inherit permittedInsecurePackages overlays;
          settings = settings // {
            cudaSupport = true;
          };
        };
        pkgsCudaPascal = {
          sourceInput = inputs.nixpkgs;
          patches = LT.ls ../patches/nixpkgs;
          inherit permittedInsecurePackages;
          # Must come first: the NUR overlays instantiate their packages against
          # `super`, so only overlays placed before them are visible there.
          overlays = [ (import ../nixos/hardware/nvidia/cuda-pascal.nix) ] ++ overlays;
          settings = settings // {
            cudaCapabilities = [ "6.1" ];
          };
        };
      };
  };
}
