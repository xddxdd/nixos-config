{
  lib,
  LT,
  config,
  ...
}:
let
  prometheusConf = ''
    vhost_traffic_status_display;
    vhost_traffic_status_display_format prometheus;

    ${lib.concatMapStringsSep "\n" (ip: "allow ${ip};") (
      LT.constants.reserved.IPv4 ++ LT.constants.reserved.IPv6
    )}
    allow 127.0.0.1;
    allow ::1;
    deny all;

    error_page 403 =444;
  '';
in
{
  lantian.nginxVhosts = {
    "_default_http" = {
      listenHTTP.enable = true;
      listenHTTP.default = true;
      listenHTTPS.enable = false;

      locations = {
        "/".return = "301 https://$host$request_uri";
        "/generate_204".return = "204";
        "/metrics".extraConfig = prometheusConf;
      };

      enableCommonLocationOptions = false;
      enableCommonVhostOptions = false;
    };

    "_default_https" = {
      listenHTTPS.default = true;

      locations = {
        "/".return = "444";
        "/generate_204".return = "204";
        "/metrics".extraConfig = prometheusConf;
      }
      // lib.optionalAttrs (config.lantian.v2ray.enable or false) {
        # Same V2Ray entry point as the regular vhosts, so clients that reach
        # this host by an unknown SNI can still use the proxy.
        "/lumine" = {
          grpcPass = "unix:/run/v2ray/v2ray.sock";
          proxyNoTimeout = true;
          extraConfig = ''
            access_log off;
          '';
        };
      };

      enableCommonLocationOptions = false;
      enableCommonVhostOptions = false;
    };

    "localhost" = {
      listenHTTP.enable = true;
      listenHTTPS.enable = false;
      root = "/var/www/localhost";
      enableCommonLocationOptions = false;
      accessibleBy = "localhost";
    };
  };

  systemd.tmpfiles.settings.nginx = {
    "/var/www/localhost"."d" = {
      mode = "755";
      user = "root";
      group = "root";
    };
  };
}
