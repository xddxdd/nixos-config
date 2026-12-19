{
  LT,
  ...
}:
let
  lapiHost = LT.hosts.colocrossing.ltnet.IPv4;
  lapiPort = LT.portStr.CrowdSec.LAPI;
  syslogFormat = "<SYSLOG_TIMESTAMP><_HOSTNAME> <SYSLOG_IDENTIFIER>[<_PID>]: <_msg>";
  journalLogs = unit: {
    source = "victorialogs";
    url = "http://127.0.0.1:${LT.portStr.VictoriaLogsBackend}";
    query = ''{job="journal",_SYSTEMD_UNIT="${unit}"} | format "${syslogFormat}"'';
    labels.type = "syslog";
  };
in
{
  services.crowdsec = {
    enable = true;
    autoUpdateService = false;
    hub.collections = [
      "crowdsecurity/linux"
      "crowdsecurity/nginx"
      "crowdsecurity/asterisk"
    ];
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
        (journalLogs "sshd.service")
        (journalLogs "nginx.service")
        (journalLogs "asterisk.service")
      ];
      parsers.s02Enrich = [
        {
          name = "lantian/ltnet-whitelist";
          description = "Whitelist events from LTNET address ranges";
          whitelist = {
            reason = "LTNET addresses are not external attack sources";
            cidr = LT.constants.ltnet.IPv4 ++ LT.constants.ltnet.IPv6;
          };
        }
        {
          name = "lantian/cache-whitelist";
          description = "Exclude Nix cache lookups on cache.lantian.pub from HTTP scenarios";
          filter = "evt.Meta.service == 'http' && evt.Meta.target_fqdn == 'cache.lantian.pub' && evt.Meta.log_type in ['http_access-log', 'http_error-log']";
          whitelist = {
            reason = "cache.lantian.pub serves Nix caches whose paths legitimately 404 on missing objects";
            expression = [
              "evt.Parsed.verb in ['GET', 'HEAD']"
            ];
          };
        }
        {
          name = "lantian/fastpit-crawl-whitelist";
          description = "Exclude the fastpit vhost from HTTP crawl detection";
          filter = "evt.Meta.service == 'http' && evt.Meta.target_fqdn == 'posts.lantian.pub' && evt.Meta.log_type in ['http_access-log', 'http_error-log']";
          whitelist = {
            reason = "posts.lantian.pub generates many distinct GET/HEAD paths by design";
            expression = [
              "evt.Parsed.verb in ['GET', 'HEAD']"
            ];
          };
        }
        {
          name = "lantian/attic-whitelist";
          description = "Exclude the attic placeholder vhost from HTTP scenarios";
          filter = "evt.Meta.service == 'http' && evt.Meta.target_fqdn == 'attic.xuyh0120.win' && evt.Meta.log_type in ['http_access-log', 'http_error-log']";
          whitelist = {
            reason = "attic.xuyh0120.win returns 400 for every path after the cache migration";
            expression = [
              "evt.Meta.http_status in ['400', '403', '404']"
            ];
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
