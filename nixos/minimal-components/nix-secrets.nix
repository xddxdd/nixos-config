{
  config,
  lib,
  LT,
  ...
}:
lib.mkIf (LT.this.hasTag LT.tags.nix-builder) {
  sops.secrets.nix-github-key.sopsFile = LT.secret "nix-builder.yaml";
  sops.secrets.nix-gitea-key.sopsFile = LT.secret "nix-builder.yaml";

  # git ignores netrc entirely, but curl-based fetches (builtins.fetchurl,
  # builtins.fetchTarball, nix-prefetch-url) and builtin:fetchurl read it, which is
  # how a private git.lantian.pub archive tarball gets authenticated. Group users
  # rather than root-only, since the fetching client is usually unprivileged.
  sops.templates.nix-netrc = {
    content = ''
      machine git.lantian.pub login lantian password ${config.sops.placeholder.nix-gitea-key}
    '';
    group = "users";
    mode = "0440";
  };

  sops.templates.nix-include = {
    content = ''
      access-tokens = github.com=${config.sops.placeholder.nix-github-key} git.lantian.pub=${config.sops.placeholder.nix-gitea-key}
      netrc-file = ${config.sops.templates.nix-netrc.path}
    '';
    mode = "0444";
  };

  nix.extraOptions = ''
    !include ${config.sops.templates.nix-include.path}
  '';
}
