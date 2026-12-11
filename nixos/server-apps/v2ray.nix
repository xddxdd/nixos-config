{
  pkgs,
  lib,
  LT,
  config,
  utils,
  ...
}:
let
  cfg = config.lantian.v2ray;

  dnsIp = config.lantian.netns.coredns-client.ipv4 or config.lantian.netns.powerdns-recursor.ipv4;

  v2rayConf = {
    inbounds = [
      {
        listen = "/run/v2ray/v2ray.sock";
        port = 0;
        protocol = "vless";
        settings = {
          clients = [
            {
              id = {
                _secret = config.sops.secrets.v2ray-key.path;
              };
            }
          ];
          decryption = "none";
        };
        sniffing = {
          destOverride = [
            "http"
            "tls"
            "quic"
          ];
          enabled = true;
        };
        streamSettings = {
          network = "xhttp";
          xhttpSettings = {
            mode = "stream-up";
            path = "/lumine";
          };
        };
      }
      {
        listen = LT.this.ltnet.IPv4;
        port = LT.port.V2Ray.SocksClient;
        protocol = "socks";
        settings.udp = true;
        sniffing = {
          destOverride = [
            "http"
            "tls"
            "quic"
          ];
          enabled = true;
        };
      }
    ];
    log = {
      access = "none";
      loglevel = "warning";
    };
    outbounds = [
      {
        protocol = "freedom";
        settings.domainStrategy = "UseIPv4";
        tag = "direct";
      }
      {
        protocol = "blackhole";
        settings.response.type = "none";
        tag = "block";
      }
      {
        protocol = "freedom";
        settings = {
          redirect = "${dnsIp}:${LT.portStr.DNS}";
          # Xray applies a default block finalrule to private destinations on
          # vless inbounds (proxy/freedom getDefaultFinalRule); without this
          # allow rule the redirect to the local recursor is blackholed and
          # proxied DNS hangs until the client gives up.
          finalRules = [
            {
              action = "allow";
              ip = [ "${dnsIp}/32" ];
            }
          ];
        };
        tag = "dns";
      }
    ];
    policy.levels."0" = {
      connIdle = 86400;
      downlinkOnly = 0;
      uplinkOnly = 0;
    };
    routing = {
      balancers = [ ];
      domainStrategy = "IPOnDemand";
      rules = [
        {
          outboundTag = "dns";
          port = 53;
          type = "field";
        }
        {
          outboundTag = "block";
          protocol = [ "bittorrent" ];
          type = "field";
        }
      ];
    };
  };

  jqSecrets = utils.genJqSecretsReplacement {
    loadCredential = true;
  } v2rayConf "/run/v2ray/config.json";
in
{
  options.lantian.v2ray = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = LT.this.hasTag LT.tags.cn-accel;
      description = ''
        Run the V2Ray (Xray) server. The configuration is identical on every
        host; cn-accel nodes run it as one of their acceleration entry points,
        other hosts opt in explicitly.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    sops.secrets.v2ray-key.sopsFile = LT.secret "common/v2ray.yaml";

    systemd.services.v2ray = {
      description = "v2ray Daemon";
      after = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];
      environment =
        let
          assets = pkgs.symlinkJoin {
            name = "v2ray-assets";
            paths = with pkgs; [
              v2ray-geoip
              v2ray-domain-list-community
            ];
          };
        in
        {
          V2RAY_LOCATION_ASSET = "${assets}/share/v2ray";
          XRAY_LOCATION_ASSET = "${assets}/share/v2ray";
        };
      script = ''
        ${lib.getExe' pkgs.coreutils "rm"} -f /run/v2ray/v2ray.sock

        ${jqSecrets.script}

        exec ${lib.getExe pkgs.xray} -config /run/v2ray/config.json
      '';
      serviceConfig = {
        LoadCredential = jqSecrets.credentials;
        User = "nginx";
        Group = "nginx";
        RuntimeDirectory = "v2ray";
        Restart = "always";
        RestartSec = 5;
        # Secret is owned by the nginx user; user namespace would unmap that uid
        PrivateUsers = false;
        # RuntimeDirectory is mounted from the host into this confined unit's
        # namespace, so the unix socket stays reachable by nginx at /run/v2ray
      };
    };
    lantian.harden.v2ray.enable = true;

    lantian.firewall.zones = {
      LTNET.tcpPorts."${LT.portStr.V2Ray.SocksClient}".type = "local";
    };
  };
}
