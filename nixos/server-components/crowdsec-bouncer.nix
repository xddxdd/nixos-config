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
    createRulesets = false;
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

  # The bouncer only manages the sets; tables, chains and drop rules live here.
  networking.nftables.tables = {
    "${config.services.crowdsec-firewall-bouncer.settings.nftables.ipv4.table}" = {
      family = "ip";
      content = ''
        set crowdsec-blacklists {
          type ipv4_addr
          flags timeout
        }

        chain ${config.services.crowdsec-firewall-bouncer.settings.nftables.ipv4.chain} {
          type filter hook input priority filter; policy accept;
          # Temporarily only apply bans to Asterisk/SIP traffic.
          ip saddr @crowdsec-blacklists tcp dport { ${LT.portStr.Asterisk.SIP.Public}, ${LT.portStr.Asterisk.SIP.TLS} } drop
          ip saddr @crowdsec-blacklists udp dport ${LT.portStr.Asterisk.SIP.Public} drop
          ip saddr @crowdsec-blacklists udp dport ${LT.portStr.Asterisk.UDPTL.Start}-${LT.portStr.Asterisk.UDPTL.End} drop
          ip saddr @crowdsec-blacklists udp dport ${LT.portStr.Asterisk.RTP.Start}-${LT.portStr.Asterisk.RTP.End} drop
        }
      '';
    };
    "${config.services.crowdsec-firewall-bouncer.settings.nftables.ipv6.table}" = {
      family = "ip6";
      content = ''
        set crowdsec6-blacklists {
          type ipv6_addr
          flags timeout
        }

        chain ${config.services.crowdsec-firewall-bouncer.settings.nftables.ipv6.chain} {
          type filter hook input priority filter; policy accept;
          # Temporarily only apply bans to Asterisk/SIP traffic.
          ip6 saddr @crowdsec6-blacklists tcp dport { ${LT.portStr.Asterisk.SIP.Public}, ${LT.portStr.Asterisk.SIP.TLS} } drop
          ip6 saddr @crowdsec6-blacklists udp dport ${LT.portStr.Asterisk.SIP.Public} drop
          ip6 saddr @crowdsec6-blacklists udp dport ${LT.portStr.Asterisk.UDPTL.Start}-${LT.portStr.Asterisk.UDPTL.End} drop
          ip6 saddr @crowdsec6-blacklists udp dport ${LT.portStr.Asterisk.RTP.Start}-${LT.portStr.Asterisk.RTP.End} drop
        }
      '';
    };
  };

  lantian.harden.crowdsec-firewall-bouncer = {
    enable = true;
    enableConfinement = false;
  };
}
