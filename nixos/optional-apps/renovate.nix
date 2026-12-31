{
  config,
  LT,
  pkgs,
  ...
}:
{
  sops.secrets.renovate-key.sopsFile = LT.secret "renovate.yaml";
  sops.secrets.renovate-github-key.sopsFile = LT.secret "renovate.yaml";

  services.renovate = {
    enable = true;
    schedule = "hourly";
    # Renovate shells out to these when binarySource = "global".
    runtimePackages = [
      pkgs.cargo
      pkgs.nodejs
    ];
    # GITHUB_COM_TOKEN is turned into a hostRule for api.github.com, which is
    # how a non-GitHub platform gets GitHub datasource authentication.
    credentials = {
      RENOVATE_TOKEN = config.sops.secrets.renovate-key.path;
      GITHUB_COM_TOKEN = config.sops.secrets.renovate-github-key.path;
    };
    settings = {
      platform = "gitea";
      endpoint = "https://git.lantian.pub/";
      autodiscover = true;
      binarySource = "global";
      onboarding = true;
      requireConfig = "required";
      onboardingConfig.extends = [ "config:recommended" ];
      automerge = false;
      allowScripts = false;
      allowPlugins = false;
      allowedCommands = [ ];
      minimumReleaseAge = "3 days";
      # The default timestamp-required would withhold updates from datasources
      # that carry no release timestamp, leaving them stuck indefinitely.
      minimumReleaseAgeBehaviour = "timestamp-optional";
      # The hourly and concurrent limits are per run across all repos
      # (defaults 2 and 10), which leaves most updates queued as rate-limited.
      prConcurrentLimit = 0;
      prHourlyLimit = 0;
    };
  };

  systemd.services.renovate = {
    unitConfig.ConditionPathExists = config.services.renovate.credentials.RENOVATE_TOKEN;
    serviceConfig = {
      Type = "oneshot";
      TimeoutStartSec = "1h";
      Restart = "no";
    };
  };

  systemd.timers.renovate.timerConfig = {
    RandomizedDelaySec = "5m";
    Persistent = true;
  };
}
