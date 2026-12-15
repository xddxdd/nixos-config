{
  lib,
  config,
  pkgs,
  LT,
  ...
}:
{
  sops.secrets.gitea-actions-token.sopsFile = LT.secret "gitea-actions.yaml";

  lantian.enablePodman = lib.mkForce true;

  lantian.firewall.zones = {
    LAN.tcpPorts."${LT.portStr.GiteaActions.Cache}".type = "local";
    LTNET.tcpPorts."${LT.portStr.GiteaActions.Metrics}".type = "local";
  };

  services.gitea-actions-runner.instances.default = {
    enable = true;
    name = config.networking.hostName;
    url = "https://git.lantian.pub";
    labels = builtins.map (n: "${n}:docker://gitea/runner-images:${n}") [
      "ubuntu-latest"
      "ubuntu-latest-slim"
      "ubuntu-latest-full"
    ];
    tokenFile = config.sops.secrets.gitea-actions-token.path;

    settings = {
      log.level = "info";
      metrics = {
        enabled = true;
        addr = "${LT.this.ltnet.IPv4}:${LT.portStr.GiteaActions.Metrics}";
      };
      cache = {
        dir = "/var/cache/gitea-actions";
        # Jobs run on the podman bridge, whose gateway is the host side.
        host = "10.88.0.1";
        port = LT.port.GiteaActions.Cache;
      };
      container = {
        network = "bridge";
        docker_host = "-";
        valid_volumes = [ "/nix/sync-servers" ];
      };
    };
  };

  # act_runner 6.0 clones action repositories by exec'ing git, but the upstream
  # NixOS module only puts coreutils (plus hostPackages, which needs a :host
  # label) on PATH, so every job died at "Prepare all required actions" with
  # exec: "git": executable file not found in $PATH.
  systemd.services.gitea-runner-default.path = [ pkgs.gitMinimal ];

  systemd.services.gitea-runner-default.serviceConfig = {
    DynamicUser = lib.mkForce false;
    User = lib.mkForce "gitea-actions";
    Group = lib.mkForce "gitea-actions";

    CacheDirectory = "gitea-actions";
    RestartSec = lib.mkForce "5s";
  };
  lantian.harden.gitea-runner-default = {
    enable = true;
    secret = true; # Docker/podman socket
  };

  users.users.gitea-actions = {
    group = "gitea-actions";
    isSystemUser = true;
  };
  users.groups.gitea-actions = { };
}
