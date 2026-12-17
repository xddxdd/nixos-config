{
  self,
  lib,
  inputs,
  ...
}:
let
  LT = import ../helpers {
    inherit lib inputs self;
  };

  pkgsNameFor =
    n:
    if LT.hosts."${n}".hasTag LT.tags."cuda-pascal" then
      "pkgsCudaPascal"
    else if LT.hosts."${n}".hasTag LT.tags.cuda then
      "pkgsWithCuda"
    else
      "pkgs";

  specialArgsFor =
    n:
    let
      inherit (LT.hosts."${n}") system;
    in
    {
      inherit self inputs;
      pkgsWithCuda = patchedPkgsFor system "pkgsWithCuda";
      LT = import ../helpers {
        inherit lib inputs self;
        inherit (self.nixosConfigurations."${n}") config pkgs;
      };
    };

  modulesFor =
    n:
    let
      inherit (LT.hosts."${n}") system;
      pkgs = patchedPkgsFor system (pkgsNameFor n);
    in
    [
      (_: {
        networking.hostName = lib.mkForce (lib.removePrefix "_" n);
        system.stateVersion = LT.constants.stateVersion;

        # Force inherit nixpkgs
        _module.args.pkgs = lib.mkForce pkgs;
      })

      # keep-sorted start
      (import (pkgs.colmena.src + "/src/nix/hive/options.nix")).deploymentOptions
      (inputs.srvos + "/shared/common/update-diff.nix")
      (inputs.srvos + "/shared/common/well-known-hosts.nix")
      inputs.honkai-railway-grub-theme.nixosModules.${system}.default
      inputs.nix-gaming.nixosModules.platformOptimizations
      inputs.nur-xddxdd.nixosModules.nix-cache-attic
      inputs.nur-xddxdd.nixosModules.openssl-conf
      inputs.nur-xddxdd.nixosModules.openssl-oqs-provider
      inputs.nur-xddxdd.nixosModules.qemu-user-static-binfmt
      inputs.nur-xddxdd.nixosModules.wireguard-remove-lingering-links
      inputs.preservation.nixosModules.preservation
      inputs.proxmox-nixos.nixosModules.proxmox-ve
      inputs.sops-nix.nixosModules.sops
      inputs.srvos.nixosModules.mixins-terminfo
      inputs.stylix.nixosModules.stylix
      # keep-sorted end

      (../hosts + "/${n}/configuration.nix")
    ]
    # LT.this reads config, which is still being computed while imports are collected,
    # so the tag check has to live here where host tags are static.
    ++ lib.optional (LT.hosts."${n}".hasTag LT.tags.nix-builder) inputs.nix-tarmac.nixosModules.default;

  patchedPkgsFor = system: pkgsName: self.allSystems."${system}"._module.args."${pkgsName}";
  patchedNixpkgsFor = system: pkgsName: self.packages."${system}"."${pkgsName}-patched";
in
{
  flake = {
    nixosConfigurations = lib.mapAttrs (
      n: _:
      let
        inherit (LT.hosts."${n}") system;
        pkgs = patchedPkgsFor system (pkgsNameFor n);
        nixpkgs = patchedNixpkgsFor system (pkgsNameFor n);
      in
      (import (nixpkgs + "/nixos/lib/eval-config.nix")) {
        inherit system pkgs;
        modules = modulesFor n;
        specialArgs = specialArgsFor n;
      }
    ) (builtins.readDir ../hosts);
  };
}
