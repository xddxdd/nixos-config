{
  pkgs,
  lib,
  LT,
  config,
  utils,
  ...
}:
let
  jqSecrets = utils.genJqSecretsReplacement {
    loadCredential = true;
  } config.services.prometheus.alertmanager.configuration "/tmp/alert-manager-substituted.yaml";
in
{
  sops.secrets.telegram-bot-token.sopsFile = LT.secret "telegram.yaml";
  sops.secrets.telegram-bot-chat-id.sopsFile = LT.secret "telegram.yaml";

  services.vmalert.instances."" = {
    enable = true;
    settings = {
      "httpListenAddr" = "127.0.0.1:${LT.portStr.Prometheus.VMAlert}";
      "evaluationInterval" = "1m";
      "datasource.url" = "http://127.0.0.1:${LT.portStr.Prometheus.Daemon}";
      "notifier.url" = [ "http://127.0.0.1:${LT.portStr.Prometheus.AlertManager}" ];
      "remoteWrite.url" = "http://127.0.0.1:${LT.portStr.Prometheus.Daemon}";
      "remoteRead.url" = "http://127.0.0.1:${LT.portStr.Prometheus.Daemon}";
      "disableAlertgroupLabel" = true;
      "external.url" = "https://prometheus.xuyh0120.win";
      "external.alert.source" = "vmui/#/?g0.expr={{.Expr|queryEscape}}";
    };

    # https://gist.github.com/globin/02496fd10a96a36f092a8e7ea0e6c7dd
    rules.groups = [
      {
        name = "node_exporter";
        rules = [
          # # SystemD service
          # {
          #   alert = "node_systemd_service_failed";
          #   expr = ''node_systemd_unit_state{state="failed"} == 1'';
          #   for = "10m";
          #   labels.severity = "warning";
          #   annotations = {
          #     summary = "⚠️ {{$labels.alias}}: Service {{$labels.name}} failed to start.";
          #     description = "{{$labels.alias}} failed to (re)start service {{$labels.name}}.";
          #   };
          # }

          # Filesystem
          {
            alert = "node_filesystem_full_90percent";
            expr = ''sort(node_filesystem_free_bytes{mountpoint="/nix"} < node_filesystem_size_bytes{mountpoint="/nix"} * 0.1)'';
            for = "10m";
            labels.severity = "warning";
            annotations = {
              summary = "⚠️ {{$labels.alias}}: Filesystem is running out of space soon.";
              description = "{{$labels.alias}} device {{$labels.device}} on {{$labels.mountpoint}} got less than 10% space left on its filesystem.";
            };
          }
          {
            alert = "node_filesystem_readonly";
            expr = ''node_filesystem_readonly{mountpoint="/nix"} == 1'';
            for = "1m";
            labels.severity = "critical";
            annotations = {
              summary = "⚠️ {{$labels.alias}}: Filesystem is readonly.";
              description = "{{$labels.alias}} device {{$labels.device}} on {{$labels.mountpoint}} is readonly.";
            };
          }

          # # System Load
          # # Disable for spurius warnings
          # (rec {
          #   alert = "node_load1_90percent";
          #   expr = ''node_load1 / (count without(cpu, mode) (node_cpu_seconds_total{mode="idle"})) >= 0.9'';
          #   for = "30m";
          #   labels.severity = "warning";
          #   annotations = {
          #     summary = "⚠️ {{$labels.alias}}: Running on high load.";
          #     description = "{{$labels.alias}} is running with > 90% total load for ${for}.";
          #   };
          # })

          # MySQL Down
          {
            alert = "node_mysql_down";
            expr = "mysql_up == 0";
            for = "10m";
            labels.severity = "critical";
            annotations = {
              summary = "⚠️ {{$labels.alias}}: MySQL down.";
              description = "{{$labels.alias}} MySQL instance is down.";
            };
          }

          # PostgreSQL Down
          {
            alert = "node_postgresql_down";
            expr = "pg_up == 0";
            for = "10m";
            labels.severity = "critical";
            annotations = {
              summary = "⚠️ {{$labels.alias}}: PostgreSQL down.";
              description = "{{$labels.alias}} PostgreSQL instance is down.";
            };
          }

          # CPU usage
          rec {
            alert = "node_cpu_util_95percent";
            expr = ''1 - avg by (instance) (irate(node_cpu_seconds_total{mode="idle"}[5m])) >= 0.95'';
            for = "1h";
            labels.severity = "warning";
            annotations = {
              summary = "⚠️ {{$labels.alias}}: High CPU utilization.";
              description = "{{$labels.alias}} has total CPU utilization over 95% for ${for}.";
            };
          }

          # RAM usage
          rec {
            alert = "node_ram_using_90percent";
            expr = "node_memory_MemFree_bytes + node_memory_Buffers_bytes + node_memory_Cached_bytes < node_memory_MemTotal_bytes * 0.1";
            for = "30m";
            labels.severity = "warning";
            annotations = {
              summary = "⚠️ {{$labels.alias}}: Using lots of RAM.";
              description = "{{$labels.alias}} is using at least 90% of its RAM for ${for}.";
            };
          }

          # Netfilter conntrack table usage
          rec {
            alert = "node_nf_conntrack_using_90percent";
            expr = "node_nf_conntrack_entries / node_nf_conntrack_entries_limit > 0.9";
            for = "10m";
            labels.severity = "warning";
            annotations = {
              summary = "⚠️ {{$labels.alias}}: Netfilter conntrack table almost full.";
              description = "{{$labels.alias}} is using over 90% of its netfilter conntrack table for ${for}.";
            };
          }
          # Netfilter conntrack low maximum limit
          rec {
            alert = "node_nf_conntrack_limit_too_low";
            expr = "node_nf_conntrack_entries_limit < 131072";
            for = "10m";
            labels.severity = "warning";
            annotations = {
              summary = "⚠️ {{$labels.alias}}: Netfilter conntrack table maximum limit is too low.";
              description = "{{$labels.alias}} has a low limit for maximum limit of its netfilter conntrack table for ${for}.";
            };
          }

          # Bird shortlived peers (frequent reconnects)
          {
            alert = "bird_shortlived_peers";
            expr = ''bird_protocol_uptime{name=~"^dn42_(.*)$", name!~"^dn42_grc_(.*)$", proto="BGP"} < 300'';
            for = "30m";
            labels.severity = "warning";
            annotations = {
              summary = "⚠️ {{$labels.alias}}: {{$labels.name}} on {{$labels.instance}} is frequently reconnecting.";
              description = "{{$labels.name}} on {{$labels.instance}} is frequently reconnecting.";
            };
          }

          # StorageBox remaining space <100G
          {
            alert = "storagebox_remaining_space";
            expr = "storagebox_disk_quota - storagebox_disk_usage < 100*1024*1024*1024";
            for = "30m";
            labels.severity = "warning";
            annotations = {
              summary = "⚠️ {{$labels.alias}}: Storage box {{$labels.name}} has <100G free space.";
              description = "Storage box {{$labels.name}} has <100G free space.";
            };
          }

          # Asterisk outbound registration rejected
          {
            alert = "asterisk_pjsip_outbound_registration";
            # Filter out sip.sdf.org for unstable server
            expr = ''asterisk_pjsip_outbound_registration_status{domain!="sip:sip.sdf.org"} == 2'';
            for = "30m";
            labels.severity = "warning";
            annotations = {
              summary = "⚠️ Asterisk outbound registration {{$labels.domain}} is failing.";
              description = "Asterisk outbound registration {{$labels.domain}} (user {{$labels.username}}) is failing.";
            };
          }

          # ACME SSL cert expiry
          {
            alert = "ssl_certificate_expiry";
            expr = "ssl_certificate_expiry_seconds < 1.5 * 86400";
            for = "30m";
            labels.severity = "warning";
            annotations = {
              summary = "⚠️ SSL cert {{$labels.path}} will expire in 1.5 days.";
              description = "SSL cert {{$labels.path}} will expire in 1.5 days.";
            };
          }

          # Gitea Actions job failures, reported by the runner's own metrics endpoint
          {
            alert = "gitea_action_job_failed";
            expr = ''increase(gitea_runner_job_total{status=~"failure|timeout"}[10m]) > 0'';
            for = "0m";
            labels.severity = "warning";
            annotations = {
              summary = "⚠️ Gitea Actions: {{ $value }} job(s) failed in the last 10 minutes.";
              description = "The actions runner on {{ $labels.instance }} reported failed or timed out jobs. Check https://git.lantian.pub/ for the failing repository.";
            };
          }

          # Without this, a dead runner looks the same as a healthy one with no failures
          {
            alert = "gitea_runner_scrape_failed";
            expr = ''up{job="gitea-runner"} == 0'';
            for = "10m";
            labels.severity = "warning";
            annotations = {
              summary = "⚠️ Gitea Actions runner metrics on {{ $labels.instance }} are unreachable.";
              description = "Gitea Actions job failures cannot be detected while the runner metrics endpoint is unavailable.";
            };
          }

          # WireGuard connectivity between servers
          {
            alert = "wireguard_handshake_no_activity";
            expr = "time() - wireguard_latest_handshake_seconds{interface=~\"wgmesh[0-9]{1,2}\"} > 300";
            for = "5m";
            labels.severity = "warning";
            annotations = {
              summary = "⚠️ {{$labels.interface}} on {{$labels.instance}} has no recent handshake.";
              description = "{{$labels.interface}} on {{$labels.instance}} has no recent handshake.";
            };
          }
        ];
      }
    ];
  };

  systemd.services.vmalert = {
    serviceConfig.RestartSec = "5s";
    wants = [
      "victoriametrics.service"
      "alertmanager.service"
    ];
    after = [
      "victoriametrics.service"
      "alertmanager.service"
    ];
  };
  lantian.harden.vmalert = {
    enable = true;
    enableTripwire = true;
    etc."vmalert/rules.yml" = true;
  };

  services.prometheus.alertmanager = {
    enable = true;
    port = LT.port.Prometheus.AlertManager;
    listenAddress = "127.0.0.1";
    webExternalUrl = "https://alert.xuyh0120.win";

    # Not compatible with genJqSecretsReplacementSnippet
    checkConfig = false;

    # Cluster gossip defaults to 0.0.0.0:9094 when unset (binding all
    # interfaces without encryption); empty string disables HA mode entirely
    extraFlags = [ "--cluster.listen-address=" ];

    configuration = {
      global = {
        smtp_from = config.programs.msmtp.accounts.default.from;
        smtp_smarthost =
          config.programs.msmtp.accounts.default.host
          + ":"
          + builtins.toString config.programs.msmtp.accounts.default.port;
        smtp_auth_username = config.programs.msmtp.accounts.default.user;
        smtp_auth_password = {
          _secret = config.sops.secrets.smtp-pass.path;
        };
        smtp_require_tls = config.programs.msmtp.accounts.default.tls_starttls;
      };
      route = {
        group_by = [
          "alertname"
          "alias"
        ];
        group_wait = "1m";
        group_interval = "10m";
        repeat_interval = "24h";
        receiver = "admin";
        routes = [
          {
            matchers = [ ''alertname="service_tripwire_execution"'' ];
            group_by = [
              "alertname"
              "host"
            ];
            group_wait = "0s";
            group_interval = "30s";
            repeat_interval = "5m";
            receiver = "admin";
          }
        ];
      };
      receivers = [
        {
          name = "admin";
          telegram_configs = [
            {
              bot_token = {
                _secret = config.sops.secrets.telegram-bot-token.path;
              };
              chat_id = {
                _secret = config.sops.secrets.telegram-bot-chat-id.path;
                # Chat ID must end up as a JSON/YAML number, so parse the
                # secret file instead of quoting its content as a string
                quote = false;
              };
              message = lib.trim ''
                {{ range .Alerts.Firing }}🔥 {{ .Labels.alertname }} - {{ .Labels.instance }} - {{ .Annotations.summary }}
                {{ end }}{{ range .Alerts.Resolved }}✅ {{ .Labels.alertname }} - {{ .Labels.instance }} - {{ .Annotations.summary }}
                {{ end }}
              '';
            }
          ];
        }
      ];
    };
  };

  systemd.services.alertmanager = {
    serviceConfig = {
      RestartSec = "5s";
      ExecStartPre = lib.mkForce (
        pkgs.writeShellScript "alertmanager-pre-start" ''
          ${jqSecrets.script}
        ''
      );
      LoadCredential = jqSecrets.credentials;
    };
  };
  lantian.harden.alertmanager.enable = true;

  lantian.nginxVhosts."alert.xuyh0120.win" = {
    locations = {
      "/" = {
        enableOAuth = true;
        proxyPass = "http://127.0.0.1:${LT.portStr.Prometheus.AlertManager}";
      };
    };

    accessibleBy = "private";
    sslCertificate = "lets-encrypt-xuyh0120.win";
    noIndex.enable = true;
  };
}
