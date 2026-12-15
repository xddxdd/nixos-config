{
  LT,
  lib,
  config,
  ...
}:
let
  _hostsWithAttrEnabled =
    attrPath:
    builtins.attrNames (
      lib.filterAttrs (
        n: v:
        # Disable crawling client nodes
        !LT.hosts."${n}".hasTag LT.tags.client
        # Check if attr is enabled
        && lib.attrByPath attrPath false v.config
      ) LT.self.nixosConfigurations
    );

  scrapeByAttr =
    {
      jobName,
      index ? null,
      port,
      attrPath,
      metricsPath ? "/metrics",
    }:
    {
      job_name = jobName;
      metrics_path = metricsPath;
      static_configs = builtins.map (
        n:
        let
          targetIP =
            if index == null then
              "${LT.hosts."${n}".ltnet.IPv4}"
            else
              "${LT.hosts."${n}".ltnet.IPv4Prefix}.${builtins.toString index}";
        in
        {
          targets = [
            "${targetIP}:${builtins.toString port}"
          ];
          labels.job = jobName;
          labels.instance = n;
        }
      ) (_hostsWithAttrEnabled attrPath);
    };
in
{
  services.victoriametrics.prometheusConfig.scrape_configs = [
    {
      job_name = "victoriametrics";
      static_configs = [
        { targets = [ config.services.victoriametrics.listenAddress ]; }
      ];
    }
    {
      job_name = "vmalert";
      static_configs = [
        { targets = [ config.services.vmalert.instances."".settings.httpListenAddr ]; }
      ];
    }
    (scrapeByAttr {
      jobName = "victorialogs";
      port = LT.port.VictoriaLogs;
      attrPath = [
        "services"
        "victorialogs"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "nginx";
      port = LT.port.HTTP;
      attrPath = [
        "services"
        "nginx"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "bird";
      port = LT.port.Prometheus.BirdExporter;
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "bird"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "mysql";
      port = LT.port.Prometheus.MySQLExporter;
      attrPath = [
        "systemd"
        "services"
        "prometheus-mysqld-exporter"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "node";
      port = LT.port.Prometheus.NodeExporter;
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "node"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "postgres";
      port = LT.port.Prometheus.PostgresExporter;
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "postgres"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "coredns";
      index = 56;
      port = LT.port.Prometheus.CoreDNS;
      attrPath = [
        "systemd"
        "services"
        "coredns"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "coredns-authoritative";
      index = 54;
      port = LT.port.Prometheus.CoreDNS;
      attrPath = [
        "systemd"
        "services"
        "coredns-authoritative"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "rasdaemon";
      port = LT.port.Prometheus.RasdaemonExporter;
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "rasdaemon"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "smartctl";
      port = LT.port.Prometheus.SmartctlExporter;
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "smartctl"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "wireguard";
      port = LT.port.Prometheus.WireGuardExporter;
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "wireguard"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "nut";
      port = LT.port.Prometheus.NUTExporter;
      metricsPath = "/ups_metrics";
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "nut"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "nut-exporter";
      port = LT.port.Prometheus.NUTExporter;
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "nut"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "knot";
      port = LT.port.Prometheus.KnotExporter;
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "knot"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "sonarr";
      port = LT.port.Prometheus.SonarrExporter;
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "exportarr-sonarr"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "radarr";
      port = LT.port.Prometheus.RadarrExporter;
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "exportarr-radarr"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "prowlarr";
      port = LT.port.Prometheus.ProwlarrExporter;
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "exportarr-prowlarr"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "bazarr";
      port = LT.port.Prometheus.BazarrExporter;
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "exportarr-bazarr"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "asterisk";
      port = LT.port.Prometheus.Asterisk;
      attrPath = [
        "services"
        "asterisk"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "acme-cert";
      port = LT.port.Prometheus.NodeCertExporter;
      attrPath = [
        "services"
        "prometheus"
        "exporters"
        "node-cert"
        "enable"
      ];
    })
    (scrapeByAttr {
      jobName = "gitea-runner";
      port = LT.port.GiteaActions.Metrics;
      attrPath = [
        "services"
        "gitea-actions-runner"
        "instances"
        "default"
        "enable"
      ];
    })
    {
      job_name = "sakura-share";
      scheme = "https";
      static_configs = [
        { targets = [ "sakura-share.one" ]; }
      ];
    }
    {
      job_name = "flapalerted";
      scheme = "https";
      metrics_path = "/flaps/metrics/prometheus";
      static_configs = [
        { targets = [ "flapalerted.lantian.pub" ]; }
      ];
    }
  ];
}
