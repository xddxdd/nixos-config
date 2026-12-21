{
  pkgs,
  lib,
  config,
  LT,
  ...
}:
let
  mkPlugin =
    pluginSrc:
    pkgs.grafanaPlugins.grafanaPlugin {
      pname = lib.removePrefix "grafana-" pluginSrc.pname;
      inherit (pluginSrc) version;
      packages.any = { inherit (pluginSrc.src) url hash; };
    };
in
{
  imports = [ ./mysql.nix ];

  sops.secrets.dex-grafana-secret.sopsFile = LT.secret "dex/grafana.yaml";
  sops.templates.grafana-env.content = ''
    GF_AUTH_GENERIC_OAUTH_CLIENT_ID=grafana
    GF_AUTH_GENERIC_OAUTH_CLIENT_SECRET=${config.sops.placeholder.dex-grafana-secret}
    GF_SMTP_PASSWORD=${config.sops.placeholder.smtp-pass}
  '';

  services.grafana = {
    enable = true;

    declarativePlugins = with pkgs.grafanaPlugins; [
      grafana-clock-panel
      grafana-piechart-panel
      grafana-polystat-panel
      grafana-worldmap-panel

      loki
      prometheus
      grafana-lokiexplore-app

      (mkPlugin LT.sources.grafana-falconlogscale-datasource)
      (mkPlugin LT.sources.grafana-yesoreyeram-infinity-datasource)
    ];

    settings = {
      auth = {
        oauth_auto_login = "true";
        oauth_allow_insecure_email_lookup = "true";
      };
      "auth.anonymous" = {
        enabled = "false";
      };
      "auth.generic_oauth" = {
        enabled = "true";
        name = "Dex";
        allow_sign_up = "true";
        scopes = "openid profile email groups offline_access";
        auth_url = "https://login.lantian.pub/auth";
        token_url = "https://login.lantian.pub/token";
        api_url = "https://login.lantian.pub/userinfo";
        role_attribute_path = "contains(groups[*], 'admin') && 'Admin' || 'Viewer'";
      };
      database = {
        type = "mysql";
        host = "/run/mysqld/mysqld.sock";
        user = "grafana";
      };
      log = {
        mode = "syslog";
        # CrowdSec LePresidente/grafana-logs needs auth failures, which error level omits.
        level = "info";
      };
      server = {
        protocol = "socket";
        domain = "dashboard.xuyh0120.win";
        root_url = "https://dashboard.xuyh0120.win/";
        socket = "/run/grafana/grafana.sock";
        socket_mode = "0777";
      };

      # Previously hardcoded in nixpkgs
      security.secret_key = "SW2YcwTIb9zpOOhoPsMm";

      smtp = with config.programs.msmtp.accounts.default; {
        enabled = true;
        inherit host user;
        from_address = from;
      };
      unified_alerting = {
        enabled = "true";
      };
    };
  };

  systemd.services.grafana.serviceConfig = {
    RestartSec = "5s";
    EnvironmentFile = config.sops.templates.grafana-env.path;
    Restart = "on-failure";
    StateDirectory = "grafana";
    SystemCallFilter = [ "@chown" ];
    ProcSubset = "all";
  };
  lantian.harden.grafana = {
    enable = true;
    enableTripwire = true;
    mysql = true;
  };

  users.users.nginx.extraGroups = [ "grafana" ];

  services.mysql = {
    ensureDatabases = [ "grafana" ];
    ensureUsers = [
      {
        name = "grafana";
        ensurePermissions = {
          "grafana.*" = "ALL PRIVILEGES";
        };
      }
    ];
  };

  lantian.nginxVhosts."dashboard.xuyh0120.win" = {
    locations = {
      "/" = {
        proxyPass = "http://unix:${config.services.grafana.settings.server.socket}";
      };
      "/api/live/" = {
        proxyPass = "http://unix:${config.services.grafana.settings.server.socket}";
        proxyWebsockets = true;
      };
    };

    accessibleBy = "private";
    sslCertificate = "lets-encrypt-xuyh0120.win";
    noIndex.enable = true;
  };
}
