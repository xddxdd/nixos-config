{
  config,
  lib,
  LT,
  ...
}:
let
  livekitHost = "matrix-livekit.lantian.pub";
  livekitKeyName = "matrix-livekit";
in
{
  sops.secrets.livekit-api-secret.sopsFile = LT.secret "livekit.yaml";
  sops.secrets.livekit-as-token.sopsFile = LT.secret "livekit.yaml";
  sops.secrets.livekit-hs-token.sopsFile = LT.secret "livekit.yaml";

  sops.templates.livekit-keyfile.content = ''
    ${livekitKeyName}: ${config.sops.placeholder.livekit-api-secret}
  '';
  sops.templates.livekit-jwt-env.content = ''
    LIVEKIT_FULL_ACCESS_HOMESERVERS=${config.networking.domain}
    LIVEKIT_AS_TOKEN=${config.sops.placeholder.livekit-as-token}
    LIVEKIT_HS_TOKEN=${config.sops.placeholder.livekit-hs-token}
    LIVEKIT_HS_SERVER_NAME=${config.networking.domain}
  '';
  sops.templates.livekit-as-registration = {
    owner = "matrix-synapse";
    group = "matrix-synapse";
    mode = "0400";
    content = ''
      id: "LiveKit JWT service"
      as_token: "${config.sops.placeholder.livekit-as-token}"
      hs_token: "${config.sops.placeholder.livekit-hs-token}"
      sender_localpart: "_lk_jwt_service"
      namespaces:
        users:
          - exclusive: false
            regex: ".*"
      url: null
      io.element.msc4502.scopes:
        - "urn:matrix:client:io.element.msc4502:rooms:is_joined"
      io.element.msc4512.proxy_prefix: "rtc/livekit"
      io.element.msc4512.proxy_url: "http://127.0.0.1:${LT.portStr.Matrix.LiveKit.JWT}"
    '';
  };

  services.matrix-synapse.settings = {
    app_service_config_files = [ config.sops.templates.livekit-as-registration.path ];
    max_event_delay_duration = "24h";
    experimental_features = {
      msc4143_enabled = true;
      msc4354_enabled = true;
      msc4502_enabled = true;
      msc4512_enabled = true;
    };
    matrix_rtc = {
      advertise_msc4195_stable = true;
      transports = [
        {
          type = "m.livekit";
          url = "wss://${livekitHost}";
        }
        {
          type = "livekit";
          url = "wss://${livekitHost}";
        }
      ];
    };
    rc_delayed_event_mgmt = {
      per_second = 1;
      burst_count = 20;
    };
  };

  services.livekit = {
    enable = true;
    keyFile = config.sops.templates.livekit-keyfile.path;
    settings = {
      port = LT.port.LiveKit.HTTP;
      bind_addresses = [ "127.0.0.1" ];
      rtc = {
        port_range_start = LT.port.Matrix.LiveKit.RTP.Start;
        port_range_end = LT.port.Matrix.LiveKit.RTP.End;
        use_external_ip = false;
        node_ip = LT.this.public.IPv4;
      };
      room.auto_create = false;
      webhook = {
        api_key = livekitKeyName;
        urls = [ "http://127.0.0.1:${LT.portStr.Matrix.LiveKit.JWT}/sfu_webhook" ];
      };
    };
  };

  services.lk-jwt-service = {
    enable = true;
    livekitUrl = "wss://${livekitHost}";
    keyFile = config.sops.templates.livekit-keyfile.path;
    port = LT.port.Matrix.LiveKit.JWT;
  };

  systemd.services = {
    livekit = {
      after = [ "sops-install-secrets.service" ];
      requires = [ "sops-install-secrets.service" ];
    };
    lk-jwt-service = {
      after = [ "sops-install-secrets.service" ];
      requires = [ "sops-install-secrets.service" ];
      serviceConfig.EnvironmentFile = config.sops.templates.livekit-jwt-env.path;
      # nixpkgs hardcodes ":${port}" (all interfaces); Synapse only needs loopback.
      environment.LIVEKIT_JWT_BIND = lib.mkForce "127.0.0.1:${LT.portStr.Matrix.LiveKit.JWT}";
    };
  };

  lantian.harden = {
    livekit.enable = true;
    lk-jwt-service.enable = true;
  };

  lantian.firewall.zones = {
    WAN.tcpPorts."${LT.portStr.LiveKit.RTC.TCP}".type = "local";
    WAN.udpPorts."${LT.portStr.Matrix.LiveKit.RTP.Start}-${LT.portStr.Matrix.LiveKit.RTP.End}".type =
      "local";
  };

  lantian.nginxVhosts.${livekitHost} = {
    locations."/" = {
      proxyPass = "http://127.0.0.1:${LT.portStr.LiveKit.HTTP}";
      proxyWebsockets = true;
      proxyNoTimeout = true;
    };

    sslCertificate = "lets-encrypt-lantian.pub";
    noIndex.enable = true;
  };
}
