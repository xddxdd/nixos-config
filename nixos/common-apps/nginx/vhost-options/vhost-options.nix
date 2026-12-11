{
  pkgs,
  lib,
  LT,
  config,
  inputs,
  ...
}@args:
let
  osConfig = config;
in
{ name, config, ... }:
let
  inherit (import ./helpers.nix args) fastcgiParams;
  authFragments = import ./auth-fragments.nix { inherit lib; };

  listenOptions = enableDefault: portDefault: defaultDefault: {
    enable = (lib.mkEnableOption "Listener") // {
      default = enableDefault;
    };
    proxyProtocol = lib.mkEnableOption "Proxy Protocol";
    port = lib.mkOption {
      type = lib.types.int;
      default = portDefault;
    };
    default = lib.mkOption {
      type = lib.types.bool;
      default = defaultDefault;
    };
  };
  listenSocketOptions = enableDefault: socketDefault: defaultDefault: {
    enable = (lib.mkEnableOption "Listener") // {
      default = enableDefault;
    };
    proxyProtocol = lib.mkEnableOption "Proxy Protocol";
    socket = lib.mkOption {
      type = lib.types.path;
      default = socketDefault;
    };
    default = lib.mkOption {
      type = lib.types.bool;
      default = defaultDefault;
    };
  };

  addCommonLocationConf =
    {
      enable ? true,
      phpfpmSocket ? null,
      blockDotfiles ? true,
    }:
    lib.recursiveUpdate (
      lib.optionalAttrs enable (
        {
          "/generate_204".extraConfig = ''
            access_log off;
            return 204;
          '';

          "/status".extraConfig = ''
            access_log off;
            stub_status on;
          '';
        }
        // lib.optionalAttrs (osConfig.lantian.v2ray.enable or false) {
          "/lumine" = {
            grpcPass = "unix:/run/v2ray/v2ray.sock";
            proxyNoTimeout = true;
            extraConfig = ''
              access_log off;
            '';
          };
        }
        // {
          "/oauth2/" = {
            proxyPass = "http://unix:/run/oauth2-proxy/oauth2-proxy.sock";
            extraConfig = ''
              proxy_set_header X-Auth-Request-Redirect $scheme://$host$request_uri;
            '';
          };

          "/oauth2/auth" = {
            proxyPass = "http://unix:/run/oauth2-proxy/oauth2-proxy.sock";
            extraConfig = ''
              proxy_set_header Content-Length "";
              proxy_pass_request_body off;
            '';
          };

          "= /444.internal".extraConfig = ''
            internal;
            return 444;
          '';

        }
        // lib.optionalAttrs (phpfpmSocket != null) {
          "~ ^.+?\\.php(/.*)?$".extraConfig = ''
            try_files $fastcgi_script_name =404;
          ''
          # A PHP location may serve as the fallback target of a try_files
          # directive in another location (e.g. "/"); inherit that location's
          # auth rules so PHP is not reachable without them.
          + authFragments.oauth config.locations."/"
          + authFragments.basicAuth config.locations."/"
          + ''
            fastcgi_split_path_info ^(.+\.php)(/.*)$;
            fastcgi_pass unix:${phpfpmSocket};
            fastcgi_index index.php;
            ${fastcgiParams}
            # PHP only, required if PHP was built with --enable-force-cgi-redirect
            fastcgi_param REDIRECT_STATUS 200;
            fastcgi_read_timeout 300s;
          '';
        }
        // lib.optionalAttrs blockDotfiles {
          "~ /\\.(?!well-known).*".extraConfig = lib.optionalString blockDotfiles ''
            access_log off;
            return 418;
          '';
        }
      )
    );

  listenDefaultFlags =
    protocol:
    [ "default_server" ]
    ++ (lib.optionals (protocol == "tcp") [
      "fastopen=100"
      "reuseport"
      "deferred"
      "so_keepalive=600:10:6"
      "multipath"
    ])
    ++ (lib.optionals (protocol == "udp") [ "reuseport" ]);

  robotsTxt = pkgs.writeText "robots.txt" ''
    User-agent: *
    Disallow: /
  '';

  generatedVhostOptions = {
    listen = lib.mkForce (
      (lib.optionals config.listenHTTP.enable [
        {
          addr = "0.0.0.0";
          inherit (config.listenHTTP) port;
          extraParameters =
            (lib.optionals config.listenHTTP.proxyProtocol [ "proxy_protocol" ])
            ++ (lib.optionals config.listenHTTP.default (listenDefaultFlags "tcp"));
        }
        {
          addr = "[::]";
          inherit (config.listenHTTP) port;
          extraParameters =
            (lib.optionals config.listenHTTP.proxyProtocol [ "proxy_protocol" ])
            ++ (lib.optionals config.listenHTTP.default (listenDefaultFlags "tcp"));
        }
      ])
      ++ (lib.optionals config.listenHTTP_Socket.enable [
        {
          addr = "unix:${config.listenHTTP_Socket.socket}";
          extraParameters =
            (lib.optionals config.listenHTTP_Socket.proxyProtocol [ "proxy_protocol" ])
            ++ (lib.optionals config.listenHTTP_Socket.default (listenDefaultFlags "unix"));
        }
      ])
      ++ (lib.optionals config.listenHTTPS.enable [
        {
          addr = "0.0.0.0";
          inherit (config.listenHTTPS) port;
          extraParameters = [
            "ssl"
          ]
          ++ (lib.optionals config.listenHTTPS.proxyProtocol [ "proxy_protocol" ])
          ++ (lib.optionals config.listenHTTPS.default (listenDefaultFlags "tcp"));
        }
        {
          addr = "0.0.0.0";
          inherit (config.listenHTTPS) port;
          extraParameters = [
            "quic"
          ]
          ++ (lib.optionals config.listenHTTPS.proxyProtocol [ "proxy_protocol" ])
          ++ (lib.optionals config.listenHTTPS.default (listenDefaultFlags "udp"));
        }
        {
          addr = "[::]";
          inherit (config.listenHTTPS) port;
          extraParameters = [
            "ssl"
          ]
          ++ (lib.optionals config.listenHTTPS.proxyProtocol [ "proxy_protocol" ])
          ++ (lib.optionals config.listenHTTPS.default (listenDefaultFlags "tcp"));
        }
        {
          addr = "[::]";
          inherit (config.listenHTTPS) port;
          extraParameters = [
            "quic"
          ]
          ++ (lib.optionals config.listenHTTPS.proxyProtocol [ "proxy_protocol" ])
          ++ (lib.optionals config.listenHTTPS.default (listenDefaultFlags "udp"));
        }
      ])
      ++ (lib.optionals config.listenHTTPS_Socket.enable [
        {
          addr = "unix:${config.listenHTTPS_Socket.socket}";
          extraParameters = [
            "ssl"
          ]
          ++ (lib.optionals config.listenHTTPS_Socket.proxyProtocol [ "proxy_protocol" ])
          ++ (lib.optionals config.listenHTTPS_Socket.default (listenDefaultFlags "unix"));
        }
      ])
      ++ (lib.optionals config.listenPlain.enable [
        {
          addr = "0.0.0.0";
          inherit (config.listenPlain) port;
          extraParameters = [
            "plain"
          ]
          ++ (lib.optionals config.listenPlain.proxyProtocol [ "proxy_protocol" ])
          ++ (lib.optionals config.listenPlain.default (listenDefaultFlags "tcp"));
        }
        {
          addr = "[::]";
          inherit (config.listenPlain) port;
          extraParameters = [
            "plain"
          ]
          ++ (lib.optionals config.listenPlain.proxyProtocol [ "proxy_protocol" ])
          ++ (lib.optionals config.listenPlain.default (listenDefaultFlags "tcp"));
        }
      ])
      ++ (lib.optionals config.listenPlainSocket.enable [
        {
          addr = "unix:${config.listenPlainSocket.socket}";
          extraParameters = [
            "plain"
          ]
          ++ (lib.optionals config.listenPlainSocket.proxyProtocol [ "proxy_protocol" ])
          ++ (lib.optionals config.listenPlainSocket.default (listenDefaultFlags "unix"));
        }
      ])
      ++ (lib.optionals config.listenGemini.enable [
        {
          addr = "0.0.0.0";
          inherit (config.listenGemini) port;
          extraParameters = [
            "ssl"
            "gemini"
          ]
          ++ (lib.optionals config.listenGemini.proxyProtocol [ "proxy_protocol" ])
          ++ (lib.optionals config.listenGemini.default (listenDefaultFlags "tcp"));
        }
        {
          addr = "[::]";
          inherit (config.listenGemini) port;
          extraParameters = [
            "ssl"
            "gemini"
          ]
          ++ (lib.optionals config.listenGemini.proxyProtocol [ "proxy_protocol" ])
          ++ (lib.optionals config.listenGemini.default (listenDefaultFlags "tcp"));
        }
      ])
      ++ (lib.optionals config.listenGeminiSocket.enable [
        {
          addr = "unix:${config.listenGeminiSocket.socket}";
          extraParameters = [
            "ssl"
            "gemini"
          ]
          ++ (lib.optionals config.listenGeminiSocket.proxyProtocol [ "proxy_protocol" ])
          ++ (lib.optionals config.listenGeminiSocket.default (listenDefaultFlags "unix"));
        }
      ])
    );

    locations =
      lib.mapAttrs (n: v: v._config) config._locationsWithCommon
      // lib.optionalAttrs (config.noIndex.enable && config.noIndex.serveRobotsTxt) {
        "= /robots.txt".alias = robotsTxt;
      };

    extraConfig =
      config.extraConfig
      + ''
        # Reject brotli-compressed request bodies
        # (libbrotli OOB write, CVE-2026-111497)
        if ($http_content_encoding ~* "\bbr\b") {
          return 415;
        }
      ''
      + (lib.optionalString (config.listenHTTPS.enable || config.listenHTTPS_Socket.enable) (
        if config.sslCertificate != null then
          ''
            ssl_certificate ${LT.nginx.getSSLCert "${config.sslCertificate}-rsa"};
            ssl_certificate_key ${LT.nginx.getSSLKey "${config.sslCertificate}-rsa"};

            ssl_certificate ${LT.nginx.getSSLCert "${config.sslCertificate}-ecc"};
            ssl_certificate_key ${LT.nginx.getSSLKey "${config.sslCertificate}-ecc"};
          ''
        else
          ''
            ssl_certificate ${osConfig.lantian.secrets.tls-snakeoil.path};
            ssl_certificate_key ${osConfig.lantian.secrets.tls-snakeoil.path};
          ''
      ))
      + (lib.optionalString config.enableCommonVhostOptions ''
        add_header X-Content-Type-Options 'nosniff';
        add_header X-Frame-Options 'SAMEORIGIN';
        add_header X-XSS-Protection '1; mode=block';

        add_header X-LT-Latency $request_time;
        add_header X-LT-SSL-ALPN $ssl_alpn_protocol;
        add_header X-LT-SSL-Cipher $ssl_cipher;
        add_header X-LT-SSL-Curve $ssl_curve;
        add_header X-LT-SSL-Protocol $ssl_protocol;
        add_header X-LT-JA4 $http_ssl_ja4;
        add_header X-LT-JA4H $http_ssl_ja4h;
        add_header X-LT-JA4ONE $http_ssl_ja4one;

        add_header Cache-Control 'private';
        add_header Referrer-Policy strict-origin-when-cross-origin;
        add_header Permissions-Policy 'interest-cohort=()';
      '')
      + (lib.optionalString
        (config.enableCommonVhostOptions && (config.listenHTTPS.enable || config.listenHTTPS_Socket.enable))
        ''
          add_header Strict-Transport-Security 'max-age=31536000;includeSubDomains;preload';
          add_header Alt-Svc 'h3=":${builtins.toString config.listenHTTPS.port}"; ma=86400';
        ''
      )
      + (lib.optionalString
        (
          (config.listenHTTP.enable && config.listenHTTP.proxyProtocol)
          || (config.listenHTTP_Socket.enable && config.listenHTTP_Socket.proxyProtocol)
          || (config.listenHTTPS.enable && config.listenHTTPS.proxyProtocol)
          || (config.listenHTTPS_Socket.enable && config.listenHTTPS_Socket.proxyProtocol)
          || (config.listenPlain.enable && config.listenPlain.proxyProtocol)
          || (config.listenPlainSocket.enable && config.listenPlainSocket.proxyProtocol)
        )
        ''
          set_real_ip_from 127.0.0.0/8;
          set_real_ip_from 198.18.0.0/15;
          set_real_ip_from fe80::/16;
          set_real_ip_from fdbc:f9dc:67ad::/48;
          real_ip_header proxy_protocol;
        ''
      )
      + (lib.optionalString config.noIndex.enable ''
        add_header X-Robots-Tag 'noindex, nofollow';
      '')
      + (lib.optionalString (config.accessibleBy == "public" && config.blockMainlandChina) ''
        ${lib.concatMapStringsSep "\n" (ip: "deny ${ip};") (
          LT.constants.china-mainland.IPv4 ++ LT.constants.china-mainland.IPv6
        )}
        allow all;
      '')
      + (lib.optionalString (config.accessibleBy == "private") ''
        ${lib.concatMapStringsSep "\n" (ip: "allow ${ip};") (
          LT.constants.ltnet.IPv4 ++ LT.constants.ltnet.IPv6
        )}
        allow 127.0.0.1;
        allow ::1;
        deny all;

        error_page 403 ${config.accessBlockAction};
      '')
      + (lib.optionalString (config.accessibleBy == "localhost") ''
        ${lib.concatMapStringsSep "\n" (ip: "allow ${ip};") LT.this._addresses}
        allow 127.0.0.1;
        allow ::1;
        deny all;

        error_page 403 ${config.accessBlockAction};
      '')
      + (lib.optionalString config.disableLiveCompression ''
        gzip off;
        gzip_static on;
        brotli off;
        brotli_static on;
        zstd off;
        zstd_static on;
      '');

    # Passthrough upstream options
    inherit (config) serverName serverAliases;

    # I set up HTTP2/HTTP3 listening by myself
    http2 = false;
    quic = false;
    http3 = false;
    http3_hq = false;
  }
  // lib.optionalAttrs (config.root != null) { root = lib.mkForce config.root; };
in
{
  options = {
    # Customized listen options
    listenHTTP = listenOptions false LT.port.HTTP false;
    listenHTTP_Socket = listenSocketOptions false "/run/nginx/http-${name}.sock" true;
    listenHTTPS = listenOptions true LT.port.HTTPS false;
    listenHTTPS_Socket = listenSocketOptions false "/run/nginx/https-${name}.sock" true;
    listenPlain = listenOptions false 0 true;
    listenPlainSocket = listenSocketOptions false "/run/nginx/plain-${name}.sock" true;
    listenGemini = listenOptions false LT.port.Gemini true;
    listenGeminiSocket = listenSocketOptions false "/run/nginx/gemini-${name}.sock" true;

    # Customized vhost options
    enableCommonLocationOptions = (lib.mkEnableOption "Add common location options") // {
      default = true;
    };
    enableCommonVhostOptions = (lib.mkEnableOption "Add common vhost options") // {
      default = true;
    };
    disableLiveCompression = lib.mkEnableOption "Disable on-the-fly compression and only use precompressed assets";

    sslCertificate = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
    };

    noIndex = {
      enable = lib.mkEnableOption "Send noindex HTTP header";
      serveRobotsTxt = (lib.mkEnableOption "Serve robots.txt that disallows crawling") // {
        default = true;
      };
    };

    phpfpmSocket = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
    };

    blockDotfiles = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };

    accessibleBy = lib.mkOption {
      type = lib.types.enum [
        "public"
        "private"
        "localhost"
      ];
      default = "public";
    };

    blockMainlandChina = lib.mkOption {
      type = lib.types.bool;
      default = false;
    };

    accessBlockAction = lib.mkOption {
      type = lib.types.str;
      default = "/444.internal";
    };

    # Upstream vhost options
    root = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
    };

    serverName = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = name;
    };

    serverAliases = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
    };

    extraConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
    };

    locations = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule (
          import ./location-options.nix {
            inherit
              pkgs
              lib
              LT
              inputs
              ;
            config = osConfig;
          }
        )
      );
      default = { };
    };

    _locationsWithCommon = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule (
          import ./location-options.nix {
            inherit
              pkgs
              lib
              LT
              inputs
              ;
            config = osConfig;
          }
        )
      );
      default = addCommonLocationConf {
        enable = config.enableCommonLocationOptions;
        inherit (config) phpfpmSocket;
        inherit (config) blockDotfiles;
      } (lib.mapAttrs (n: v: builtins.removeAttrs v [ "_config" ]) config.locations);
    };

    _config = lib.mkOption {
      readOnly = true;
      default = generatedVhostOptions;
    };
  };
}
