{
  LT,
  ...
}:
let
  lapiHost = LT.hosts.colocrossing.ltnet.IPv4;
  lapiPort = LT.portStr.CrowdSec.LAPI;
  syslogFormat = "<_time> <_HOSTNAME> <SYSLOG_IDENTIFIER>[<_PID>]: <_msg>";
  journalLogsAs = program: unit: {
    source = "victorialogs";
    url = "http://127.0.0.1:${LT.portStr.VictoriaLogsBackend}";
    query = ''{job="journal",_SYSTEMD_UNIT="${unit}"} | format "<_time> <_HOSTNAME> ${program}[<_PID>]: <_msg>"'';
    labels.type = "syslog";
  };
  fileLogs = program: job: {
    source = "victorialogs";
    url = "http://127.0.0.1:${LT.portStr.VictoriaLogsBackend}";
    query = ''{job="${job}"} | format "<_time> <host> ${program}[1]: <_msg>"'';
    labels.type = "syslog";
  };
in
{
  services.crowdsec = {
    enable = true;
    autoUpdateService = false;
    hub = {
      collections = [
        "crowdsecurity/linux"
        "crowdsecurity/nginx"
        "crowdsecurity/asterisk"
        "crowdsecurity/wordpress"
        "crowdsecurity/nextcloud"
        "crowdsecurity/mysql"
        "crowdsecurity/pgsql"
        "crowdsecurity/smb"
        "crowdsecurity/endlessh"
        "fulljackz/proxmox"
        "tntdruid/radicale"
        "gilbsgilbs/qbittorrent"
        "schiz0phr3ne/sonarr"
        "schiz0phr3ne/radarr"
        "schiz0phr3ne/prowlarr"
      ];
      parsers = [
        "crowdsecurity/actual-budget-whitelist"
        "crowdsecurity/jellyfin-whitelist"
        "pscriptos/matrix-media-whitelist"
        "Dominic-Wagner/vaultwarden-logs"
        "LePresidente/gitea-logs"
        "LePresidente/grafana-logs"
        "LePresidente/jellyfin-logs"
        "gauth-fr/immich-logs"
        "jbowdre/miniflux-logs"
      ];
      scenarios = [
        "Dominic-Wagner/vaultwarden-bf"
        "LePresidente/gitea-bf"
        "LePresidente/grafana-bf"
        "LePresidente/jellyfin-bf"
        "gauth-fr/immich-bf"
        "jbowdre/miniflux-bf"
      ];
      postoverflows = [
        "pscriptos/matrix-whitelist"
      ];
    };
    settings.console.configuration = {
      share_manual_decisions = true;
      share_tainted = true;
      share_custom = false;
      share_context = true;
    };
    settings = {
      config.api.server = {
        enable = true;
        listen_uri = "${lapiHost}:${lapiPort}";
        online_client.credentials_path = "/var/lib/crowdsec/data/online_api_credentials.yaml";
      };
      acquisitions = [
        {
          source = "victorialogs";
          url = "http://127.0.0.1:${LT.portStr.VictoriaLogsBackend}";
          query = ''{job="journal"} _SYSTEMD_UNIT:~"^(sshd|nginx|asterisk|endlessh|gitea|vaultwarden|immich-server|miniflux|radicale|nextcloud-cron|phpfpm-nextcloud|sonarr|radarr|prowlarr|jellyfin|postgresql|pvedaemon)[.]service$" | format "${syslogFormat}"'';
          labels.type = "syslog";
        }
        (journalLogsAs "grafana" "grafana.service")
        (journalLogsAs "mysql" "mysql.service")
        (fileLogs "qbittorrent" "qbittorrent")
        (fileLogs "smb" "smb")
      ];
      postOverflows.s01Whitelist = [
        {
          name = "lantian/http-scenario-whitelist";
          description = "Whitelist all alerts from HTTP crawling and probing scenarios";
          whitelist = {
            reason = "Do not generate decisions from HTTP crawling or probing detection";
            expression = [
              "evt.Overflow.Alert.GetScenario() in ['crowdsecurity/http-crawl-non_statics', 'crowdsecurity/http-probing']"
            ];
          };
        }
      ];
      parsers.s02Enrich = [
        {
          name = "lantian/private-whitelist";
          description = "Whitelist events from private and reserved address ranges";
          whitelist = {
            reason = "Private and reserved addresses are not external attack sources";
            cidr = LT.constants.reservedFull.IPv4 ++ LT.constants.reservedFull.IPv6;
          };
        }
      ];
      parsers.s01Parse = [
        {
          name = "lantian/nginx-custom-logs";
          description = "Parse the lantian nginx custom access log format";
          filter = "evt.Parsed.program startsWith 'nginx'";
          onsuccess = "next_stage";
          grok = {
            pattern = ''(%{IPORHOST:remote_addr}) (%{NOTSPACE:target_fqdn}) (%{NOTSPACE:remote_user}) \[%{HTTPDATE:time_local}\] "%{WORD:verb} %{DATA:request} HTTP/%{NUMBER:http_version}" %{NUMBER:status} %{NUMBER:body_bytes_sent} "%{DATA:http_referer}" "%{DATA:http_user_agent}" JA4=%{NOTSPACE:ja4} JA4H=%{NOTSPACE:ja4h} JA4ONE=%{NOTSPACE:ja4one}'';
            apply_on = "message";
          };
          statics = [
            {
              meta = "log_type";
              value = "http_access-log";
            }
            {
              meta = "service";
              value = "http";
            }
            {
              meta = "source_ip";
              expression = "evt.Parsed.remote_addr";
            }
            {
              meta = "http_status";
              expression = "evt.Parsed.status";
            }
            {
              meta = "http_path";
              expression = "evt.Parsed.request";
            }
            {
              meta = "http_verb";
              expression = "evt.Parsed.verb";
            }
            {
              meta = "http_user_agent";
              expression = "evt.Parsed.http_user_agent";
            }
            {
              meta = "target_fqdn";
              expression = "evt.Parsed.target_fqdn";
            }
            {
              target = "evt.StrTime";
              expression = "evt.Parsed.time_local";
            }
          ];
        }
      ];
    };
  };

  lantian.harden.crowdsec = {
    enable = true;
    enableConfinement = false;
  };

  lantian.firewall.zones.LTNET.tcpPorts."${LT.portStr.CrowdSec.LAPI}".type = "local";
}
