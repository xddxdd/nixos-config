{
  lib,
  LT,
  config,
  pkgs,
  inputs,
  ...
}:
let
  allowedUsers = [
    "@wheel"
    "@hydra"
    "nix-ssh"
    "root"
  ];
  sshKeysForNixServe = import (inputs.secrets + "/ssh/nix-builder.nix");
in
{
  imports = [ inputs.nix-tarmac.nixosModules.default ];

  # nix-tarmac's dispatcher also bundles a plugin built from its own nix-git pin,
  # which predates Nix's libgit2 2.0 support and does not compile against the
  # libgit2 nixpkgs now gives nixComponents_git. Build it against this host's Nix.
  nix-tarmac.package = lib.mkIf (LT.this.hasTag LT.tags.nix-builder) (
    lib.mkForce (pkgs.callPackage "${inputs.nix-tarmac + "/packages.nix"}" { }).default
  );

  # The module above installs the loader unconditionally; only build hosts fetch
  # tarballs through it.
  nix.settings.plugin-files = lib.mkIf (!(LT.this.hasTag LT.tags.nix-builder)) (lib.mkForce [ ]);

  nix = {
    # Client hosts run niets: Nix with the iets evaluator embedded behind the
    # same CLI, so evaluation is parallel. Same upstream Nix release otherwise.
    package = if LT.this.hasTag LT.tags.client then pkgs.niets else pkgs.nixVersions.latest;

    sshServe = {
      enable = LT.this.hasTag LT.tags.nix-builder;
      # nix-ssh must stay in allowedUsers above for trusted-users/allowed-users
      # access; nix.sshServe.trusted would only duplicate the entry.
      keys = sshKeysForNixServe;
      protocol = "ssh-ng";
    };

    # Build hosts serve Nix to other machines (nix.sshServe, Hydra). Client
    # hosts also need it: Home Manager activates as the non-root user and can
    # only write to the multi-user store through the daemon. Everywhere else
    # root builds against the local store directly and the socket plus its
    # per-connection daemon processes are pure overhead.
    daemon.enable = LT.this.hasTag LT.tags.nix-builder || LT.this.hasTag LT.tags.client;

    daemonCPUSchedPolicy = "idle";
    daemonIOSchedClass = "idle";
    daemonIOSchedPriority = 7;

    gc = {
      automatic = true;
      options = "--delete-older-than 7d";
      randomizedDelaySec = "1h";
    };
    optimise.automatic = true;

    nrBuildUsers = 0;
    settings = {
      allowed-users = lib.mkForce allowedUsers;
      auto-allocate-uids = true;
      auto-optimise-store = true;
      build-dir = "/var/cache/nix";
      builders-use-substitutes = true;
      connect-timeout = 5;
      # download-buffer-size = 1024 * 1024 * 1024;  # Removed in Lix
      experimental-features = lib.mkForce [
        "nix-command"
        "flakes"
        "auto-allocate-uids"
        "cgroups"
      ];
      extra-experimental-features = lib.mkForce [
        "nix-command"
        "flakes"
        "auto-allocate-uids"
        "cgroups"
      ];
      fallback = true;
      keep-going = true;
      keep-outputs = true;
      log-lines = 25;
      max-free = 1000 * 1000 * 1000;
      min-free = 128 * 1000 * 1000;
      trusted-users = allowedUsers;
      use-cgroups = true;
      warn-dirty = false;
      use-xdg-base-directories = true;

      # # Determinate Nix specific
      # eval-cores = 0;
      # max-jobs = "auto";
      # lazy-trees = true;

      substituters = [ "https://cache.nixos.org" ] ++ config.nix.settings.trusted-substituters;
      system-features =
        lib.optionals (LT.this.system == "x86_64-linux") [ "gccarch-x86-64" ]
        ++ lib.optionals (LT.this.x86ArchLevel != null && LT.this.x86ArchLevel >= 2) [ "gccarch-x86-64-v2" ]
        ++ lib.optionals (LT.this.x86ArchLevel != null && LT.this.x86ArchLevel >= 3) [ "gccarch-x86-64-v3" ]
        ++ lib.optionals (LT.this.x86ArchLevel != null && LT.this.x86ArchLevel >= 4) [
          "gccarch-x86-64-v4"
        ];
      trusted-substituters = LT.constants.nix.substituters;
      inherit (LT.constants.nix) trusted-public-keys;
    };
  };

  # The unit itself comes from the nix package's systemd units, added only when
  # nix.daemon.enable is set. Defining serviceConfig alone would leave a unit
  # with no ExecStart on hosts without the daemon.
  systemd.services.nix-daemon = lib.mkIf (LT.this.hasTag LT.tags.nix-builder) {
    serviceConfig = {
      CacheDirectory = "nix";
      Nice = 19;
      OOMScoreAdjust = 1000;
    };
  };

  # Save disk space
  nixpkgs.flake = {
    setFlakeRegistry = false;
    setNixPath = false;
  };
}
