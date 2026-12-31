{
  pkgs,
  lib,
  LT,
  config,
  ...
}:
let
  blackboxExporterHost = "${config.services.prometheus.exporters.blackbox.listenAddress}:${builtins.toString config.services.prometheus.exporters.blackbox.port}";

  httpMonitorTargets = [
    # Doesn't include main blog as that's monitored by UptimeRobot

    # 3rd party backup hostings for main blog
    # These have limited bandwidth quotas; probe a tiny static file (64B) instead of the
    # 57KB home page, which would burn ~80GB/month per host at the 1m scrape interval.
    "https://github-pages.lantian.pub/robots.txt"
    "https://netlify.lantian.pub/robots.txt"
    "https://render.lantian.pub/robots.txt"
    "https://vercel.lantian.pub/robots.txt"

    # Services under lantian.pub
    "https://cache.lantian.pub"
    "https://comments.lantian.pub"
    "https://element.lantian.pub"
    "https://flapalerted.lantian.pub"
    "https://git.lantian.pub"
    "https://lab.lantian.pub"
    "https://lg.lantian.pub"
    "https://login.lantian.pub"
    "https://matrix.lantian.pub/_matrix/client/versions"
    "https://sip.lantian.pub"
    "https://tools.lantian.pub"
    "https://whois.lantian.pub"

    # Services under xuyh0120.win
    "https://alert.xuyh0120.win"
    "https://asf.xuyh0120.win"
    # "https://books.xuyh0120.win"
    "https://bitwarden.xuyh0120.win"
    "https://cal.xuyh0120.win"
    "https://dashboard.xuyh0120.win"
    "https://jellyfin.xuyh0120.win"
    "https://lab.xuyh0120.win"
    "https://netbox.xuyh0120.win"
    "https://prometheus.xuyh0120.win"
    "https://rss.xuyh0120.win"
    "https://stats.xuyh0120.win"
    # "https://tachidesk.xuyh0120.win"
  ];

  axisnowHttpTargets = [
    "https://3amcloud.axisnow.lantian.pub"
    "https://anti-ddos.axisnow.lantian.pub"
    "https://axisnow.axisnow.lantian.pub"
    "https://cloudbays.axisnow.lantian.pub"
    "https://cloudleadinno.axisnow.lantian.pub"
    "https://deepedge.axisnow.lantian.pub"
    "https://dreamcloud.axisnow.lantian.pub"
    "https://moack.axisnow.lantian.pub"
    "https://starvm.axisnow.lantian.pub"
    "https://xnet.axisnow.lantian.pub"
  ];

  monitoredHosts = lib.filterAttrs (
    n: v: v.hasTag LT.tags.server && v.hasTag LT.tags.public-facing
  ) LT.hosts;

  # Cannot monitor self due to hairpin NAT issue
  monitoredHostsExceptSelf = lib.filterAttrs (n: v: n != config.networking.hostName) monitoredHosts;

  httpPublicFacingHosts = lib.mapAttrsToList (n: v: "https://${n}.lantian.pub") monitoredHosts;

  publicFacingHostsExceptSelf =
    port:
    lib.mapAttrsToList (
      n: v: "${n}.lantian.pub" + lib.optionalString (port != null) ":${builtins.toString port}"
    ) monitoredHostsExceptSelf;

  relabelConfigs = [
    {
      source_labels = [ "__address__" ];
      target_label = "__param_target";
    }
    {
      source_labels = [ "__param_target" ];
      target_label = "instance";
    }
    {
      target_label = "__address__";
      replacement = blackboxExporterHost;
    }
  ];

  canaryIPv4Targets = lib.mapAttrsToList (_: v: "${v.public.IPv4}:${LT.portStr.FirewallCanary}") (
    lib.filterAttrs (_: v: v.public.IPv4 != null) LT.otherHosts
  );

  canaryIPv6Targets = lib.flatten (
    lib.mapAttrsToList (
      _: v:
      lib.optional (v.public.IPv6 != null) "[${v.public.IPv6}]:${LT.portStr.FirewallCanary}"
      ++ lib.optional (v.public.IPv6Alt != null) "[${v.public.IPv6Alt}]:${LT.portStr.FirewallCanary}"
    ) LT.otherHosts
  );
in
{
  services.prometheus.exporters.blackbox = {
    enable = true;
    port = LT.port.Prometheus.BlackboxExporter;
    listenAddress = "127.0.0.1";
    # 探针日志默认 INFO 级，https_2xx 的 OAuth 重定向每轮都要打两条；exporter 自身日志不受影响。
    extraFlags = [ "--log.prober=error" ];
    configFile = pkgs.writeText "config.yaml" (
      builtins.toJSON {
        modules = {
          https_2xx = {
            prober = "http";
            timeout = "15s";
            http = {
              fail_if_not_ssl = true;
              valid_status_codes = [
                200
                204
                206
                301
                302
                303
                304
                307
                308
                401
              ];
              follow_redirects = false;
            };
          };
          dns = {
            prober = "dns";
            timeout = "15s";
            dns = {
              query_name = "lantian.dn42";
              query_type = "A";
            };
          };
          gopher = {
            prober = "tcp";
            timeout = "15s";
            tcp.query_response = [
              { send = "/\r\n"; }
              { expect = "gopher\\.lantian\\."; }
            ];
          };
          whois = {
            prober = "tcp";
            timeout = "15s";
            tcp.query_response = [
              { send = "AS4242422547\r\n"; }
              { expect = "LANTIAN-DN42"; }
            ];
          };
          firewall_canary_ipv4 = {
            prober = "tcp";
            timeout = "10s";
            tcp.preferred_ip_protocol = "ip4";
          };
          firewall_canary_ipv6 = {
            prober = "tcp";
            timeout = "10s";
            tcp.preferred_ip_protocol = "ip6";
          };
        };
      }
    );
  };

  services.victoriametrics.prometheusConfig.scrape_configs = [
    {
      job_name = "blackbox_exporter";
      static_configs = [ { targets = [ blackboxExporterHost ]; } ];
    }
    {
      job_name = "https_2xx";
      scrape_interval = "1m";
      metrics_path = "/probe";
      params.module = [ "https_2xx" ];
      static_configs = [ { targets = httpMonitorTargets ++ httpPublicFacingHosts; } ];
      relabel_configs = relabelConfigs;
    }
    {
      job_name = "axisnow_https_2xx";
      scrape_interval = "1h";
      metrics_path = "/probe";
      params.module = [ "https_2xx" ];
      static_configs = [ { targets = axisnowHttpTargets; } ];
      relabel_configs = relabelConfigs;
    }
    {
      job_name = "dns";
      scrape_interval = "1m";
      metrics_path = "/probe";
      params.module = [ "dns" ];
      static_configs = [ { targets = publicFacingHostsExceptSelf null; } ];
      relabel_configs = relabelConfigs;
    }
    {
      job_name = "gopher";
      scrape_interval = "1m";
      metrics_path = "/probe";
      params.module = [ "gopher" ];
      static_configs = [ { targets = publicFacingHostsExceptSelf 70; } ];
      relabel_configs = relabelConfigs;
    }
    {
      job_name = "whois";
      scrape_interval = "1m";
      metrics_path = "/probe";
      params.module = [ "whois" ];
      static_configs = [ { targets = publicFacingHostsExceptSelf 43; } ];
      relabel_configs = relabelConfigs;
    }
    {
      job_name = "firewall_canary_ipv4";
      scrape_interval = "1m";
      metrics_path = "/probe";
      params.module = [ "firewall_canary_ipv4" ];
      static_configs = [ { targets = canaryIPv4Targets; } ];
      relabel_configs = relabelConfigs;
    }
    {
      job_name = "firewall_canary_ipv6";
      scrape_interval = "1m";
      metrics_path = "/probe";
      params.module = [ "firewall_canary_ipv6" ];
      static_configs = [ { targets = canaryIPv6Targets; } ];
      relabel_configs = relabelConfigs;
    }
  ];

  services.vmalert.instances."".rules.groups = [
    {
      name = "blackbox_exporter";
      rules = [
        {
          alert = "https_2xx_web_service_failed";
          expr = ''probe_success{job="https_2xx"} == 0'';
          for = "15m";
          labels.severity = "warning";
          annotations = {
            summary = "⚠️ {{$labels.alias}}: Web service {{$labels.name}} failed.";
            description = "{{$labels.alias}} is not returning status code 200 for {{$labels.name}}.";
          };
        }
        {
          alert = "dns_service_failed";
          expr = ''probe_success{job="dns"} == 0'';
          for = "15m";
          labels.severity = "warning";
          annotations = {
            summary = "⚠️ {{$labels.alias}}: DNS service {{$labels.name}} failed.";
            description = "{{$labels.alias}} is not returning DNS response for {{$labels.name}}.";
          };
        }
        {
          alert = "gopher_service_failed";
          expr = ''probe_success{job="gopher"} == 0'';
          for = "15m";
          labels.severity = "warning";
          annotations = {
            summary = "⚠️ {{$labels.alias}}: Gopher service {{$labels.name}} failed.";
            description = "{{$labels.alias}} is not returning Gopher response for {{$labels.name}}.";
          };
        }
        {
          alert = "whois_service_failed";
          expr = ''probe_success{job="whois"} == 0'';
          for = "15m";
          labels.severity = "warning";
          annotations = {
            summary = "⚠️ {{$labels.alias}}: WHOIS service {{$labels.name}} failed.";
            description = "{{$labels.alias}} is not returning WHOIS response for {{$labels.name}}.";
          };
        }
        {
          alert = "firewall_canary_port_open";
          expr = ''probe_success{job=~"firewall_canary_.+"} == 1'';
          for = "5m";
          labels.severity = "critical";
          annotations = {
            summary = "🔥 Firewall canary port ${LT.portStr.FirewallCanary} is reachable on {{$labels.instance}}.";
            description = "A firewall is no longer blocking TCP port ${LT.portStr.FirewallCanary} on {{$labels.instance}}.";
          };
        }
      ];
    }
  ];

  systemd.services."prometheus-blackbox-exporter".serviceConfig = {
    RestartSec = "5s";
  };
  lantian.harden.prometheus-blackbox-exporter = {
    enable = true;
    enableTripwire = true;
  };
}
