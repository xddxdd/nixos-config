{
  config,
  LT,
  ...
}:
{
  sops.secrets.crowdsec-bouncer-key = {
    sopsFile = LT.secret "per-host/crowdsec/${config.networking.hostName}.yaml";
    key = "bouncer-key";
  };

  services.crowdsec-firewall-bouncer = {
    enable = true;
    registerBouncer.enable = false;
    createRulesets = true;
    secrets.apiKeyPath = config.sops.secrets.crowdsec-bouncer-key.path;
    settings = {
      mode = "nftables";
      api_url = "http://${LT.hosts.colocrossing.ltnet.IPv4}:${LT.portStr.CrowdSec.LAPI}";
      log_mode = "stdout";
    };
  };

  systemd.services.crowdsec-firewall-bouncer.serviceConfig = {
    Restart = "always";
    RestartSec = "5s";
  };

  lantian.harden.crowdsec-firewall-bouncer = {
    enable = true;
    enableConfinement = false;
  };
}
