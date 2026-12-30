{
  lib,
  LT,
  config,
  ...
}:
let
  federationVersion = builtins.toJSON {
    server = {
      name = "Lan Tian";
      version = "2.3.3";
    };
  };
in
{
  imports = [ ../postgresql.nix ];

  sops.templates.matrix-oidc-client-secret = {
    owner = "matrix-synapse";
    group = "matrix-synapse";
    mode = "0400";
    content = "${config.sops.placeholder.dex-matrix-secret}";
  };

  services.matrix-synapse = {
    enable = true;
    enableRegistrationScript = false;
    configureRedisLocally = true;

    log.root.level = "WARNING";

    plugins = with config.services.matrix-synapse.package.plugins; [
      matrix-http-rendezvous-synapse
      matrix-synapse-mjolnir-antispam
    ];

    settings = {
      public_baseurl = "https://matrix.lantian.pub";
      server_name = config.networking.domain;
      password_config.enabled = true;
      account_threepid_delegates = {
        msisdn = "https://vector.im";
      };
      database = {
        args.user = "matrix-synapse";
        args.database = "matrix-synapse";
        name = "psycopg2";
      };
      listeners = [
        # Client API must be on main process for admin API
        {
          path = "/run/matrix-synapse/client.sock";
          type = "http";
          resources = [
            {
              names = [ "client" ];
              compress = false;
            }
          ];
        }
        {
          path = "/run/matrix-synapse/replication.sock";
          type = "http";
          resources = [
            {
              names = [ "replication" ];
              compress = false;
            }
          ];
        }
      ];

      # Workers config
      instance_map = {
        main.path = "/run/matrix-synapse/replication.sock";
        events_persister.path = "/run/matrix-synapse/events_persister.sock";
      };
      federation_sender_instances = [ "federation_sender" ];
      run_background_tasks_on = "background_worker";
      update_user_directory_from_worker = "user_directory_updater";
      stream_writers.events = [ "events_persister" ];

      # Outbound requests (federation, identity, push) and URL previews must
      # never reach reserved addresses, including dn42 and neonetwork. The
      # exact current-host LTNET addresses are whitelisted so Synapse can reach
      # local Dex for OIDC discovery. No other ip_range_whitelist exceptions.
      ip_range_blacklist = LT.constants.reservedFull.IPv4 ++ LT.constants.reservedFull.IPv6;
      ip_range_whitelist = [
        "${LT.this.ltnet.IPv4}/32"
        "${LT.this.ltnet.IPv6}/128"
      ];
      admin_contact = "lantian@lantian.pub";

      forgotten_room_retention_period = "7d";

      enable_media_repo = true;
      media_store_path = "${config.services.matrix-synapse.dataDir}/media";
      media_storage_providers = [
        {
          module = "file_system";
          store_local = false;
          store_remote = true;
          store_synchronous = true;
          config.directory = "${config.services.matrix-synapse.dataDir}/remote-media";
        }
      ];
      max_upload_size = "500M";
      dynamic_thumbnails = true;
      url_preview_enabled = true;
      url_preview_ip_range_blacklist = LT.constants.reservedFull.IPv4 ++ LT.constants.reservedFull.IPv6;
      remote_media_download_burst_count = "1G";
      remote_media_download_per_second = "1G";

      modules = [
        {
          module = "matrix_http_rendezvous_synapse.SynapseRendezvousModule";
          config.prefix = "/_synapse/client/org.matrix.msc3886/rendezvous";
        }
        {
          module = "mjolnir.Module";
          config = {
            block_invites = true;
            block_messages = false;
            block_usernames = false;
            ban_lists = [ ];
          };
        }
      ];

      experimental_features = {
        msc3886_endpoint = "/_synapse/client/org.matrix.msc3886/rendezvous";
      };

      oidc_providers = [
        {
          idp_id = "dex";
          idp_name = "Dex";
          issuer = "https://login.lantian.pub";
          client_id = "matrix";
          client_secret_path = config.sops.templates.matrix-oidc-client-secret.path;
          scopes = [
            "openid"
            "profile"
            "email"
          ];
          allow_existing_users = true;
          enable_registration = false;
          user_mapping_provider.config = {
            localpart_template = "{{ user.preferred_username }}";
            display_name_template = "{{ user.name }}";
            email_template = "{{ user.email }}";
          };
        }
      ];

      sso.client_whitelist = [
        "https://element.lantian.pub/"
        "https://matrix.lantian.pub/"
      ];
      # Increase rate limit
      rc_admin_redaction = {
        per_second = 100;
        burst_count = 100;
      };
      rc_joins = {
        local = {
          per_second = 1;
          burst_count = 10;
        };
        remote = {
          per_second = 1;
          burst_count = 10;
        };
      };
      rc_joins_per_room = {
        per_second = 1;
        burst_count = 10;
      };
      rc_login = {
        address = {
          per_second = 1;
          burst_count = 5;
        };
        account = {
          per_second = 1;
          burst_count = 5;
        };
        failed_attempts = {
          per_second = 3.0e-3;
          burst_count = 3;
        };
      };
      rc_message = {
        per_second = 5;
        burst_count = 30;
      };
    };

    workers = {
      "federation_sender" = { };
      "federation_receiver" = {
        worker_listeners = [
          {
            path = "/run/matrix-synapse/federation.sock";
            type = "http";
            resources = [
              {
                names = [ "federation" ];
                compress = false;
              }
            ];
          }
        ];
      };
      "events_persister" = {
        worker_listeners = [
          {
            path = "/run/matrix-synapse/events_persister.sock";
            type = "http";
            resources = [
              {
                names = [ "replication" ];
                compress = false;
              }
            ];
          }
        ];
      };
      "background_worker" = { };
      "user_directory_updater" = { };
    };
  };

  users.groups.matrix-synapse.members = [ "nginx" ];

  systemd.services =
    let
      args = {
        RestartSec = "5s";
        MemoryDenyWriteExecute = false;
        StateDirectory = "matrix-synapse";
        RuntimeDirectory = "matrix-synapse";
        RuntimeDirectoryPreserve = lib.mkForce true;
        BindReadOnlyPaths = [
          config.sops.templates.livekit-as-registration.path
          config.sops.templates.matrix-oidc-client-secret.path
        ];
      };
    in
    {
      matrix-synapse = {
        after = [
          "postgresql.target"
          "sops-install-secrets.service"
        ];
        requires = [ "sops-install-secrets.service" ];
        environment = {
          SYNAPSE_ASYNC_IO_REACTOR = "1";
        };
        serviceConfig = args;
      };
      redis-matrix-synapse.serviceConfig = {
        Restart = "always";
        RestartSec = 5;
      };
    }
    // (lib.mapAttrs' (
      n: _:
      lib.nameValuePair "matrix-synapse-worker-${n}" {
        serviceConfig = args;
      }
    ) config.services.matrix-synapse.workers);

  lantian.harden = {
    matrix-synapse = {
      enable = true;
      postgresql = true;
      redis = "matrix-synapse";
    };
  }
  // (lib.mapAttrs' (
    n: _:
    lib.nameValuePair "matrix-synapse-worker-${n}" {
      enable = true;
      postgresql = true;
      redis = "matrix-synapse";
    }
  ) config.services.matrix-synapse.workers);

  services.postgresql = {
    ensureDatabases = [ "matrix-synapse" ];
    ensureUsers = [
      {
        name = "matrix-synapse";
        ensureDBOwnership = true;
      }
    ];
  };

  # Matrix federation must be reachable from WAN
  lantian.firewall.zones = {
    WAN.tcpPorts."${LT.portStr.Matrix.Public}".type = "local";
  };

  lantian.nginxVhosts."matrix-federation.lantian.pub" = {
    listenHTTPS.port = LT.port.Matrix.Public;

    serverAliases = [
      "matrix.lantian.pub"
      config.services.matrix-synapse.settings.server_name
    ];
    locations = {
      "/" = {
        proxyPass = "http://unix:/run/matrix-synapse/federation.sock";
        proxyWebsockets = true;
        proxyNoTimeout = true;
      };

      "= /_matrix/federation/v1/version" = {
        return = "200 '${federationVersion}'";
        extraConfig = ''
          default_type application/json;
        '';
      };
    };

    sslCertificate = "lets-encrypt-lantian.pub";
    noIndex.enable = true;
  };

  lantian.nginxVhosts."matrix-client.lantian.pub" = {
    serverAliases = [ "matrix.lantian.pub" ];
    locations = {
      "/" = {
        proxyPass = "http://unix:/run/matrix-synapse/client.sock";
        proxyWebsockets = true;
        proxyNoTimeout = true;
      };

      # Overwrite well-known info
      "= /.well-known/matrix/server" = {
        allowCORS = true;
        return = "200 '${LT.constants.matrixWellKnown.server}'";
        extraConfig = ''
          default_type application/json;
        '';
      };
      "= /.well-known/matrix/client" = {
        allowCORS = true;
        return = "200 '${LT.constants.matrixWellKnown.client}'";
        extraConfig = ''
          default_type application/json;
        '';
      };

      # Block registration and email-based password recovery
      "~ ^/_matrix/client/(r0|v3|unstable)/register($|/)".return = "418";
      "~ ^/_matrix/client/unstable/registration/[^/]+/submit_token$".return = "418";
      "~ ^/_matrix/client/(r0|v3|unstable)/account/password/[^/]+/requestToken$".return = "418";
      "~ ^/_synapse/client/password_reset/".return = "418";
    };

    sslCertificate = "lets-encrypt-lantian.pub";
    noIndex.enable = true;
  };

  systemd.tmpfiles.settings = {
    matrix-synapse = {
      "/var/lib/matrix-synapse/media".d = {
        mode = "755";
        user = "matrix-synapse";
        group = "matrix-synapse";
      };
      "/var/lib/matrix-synapse/remote-media".d = {
        mode = "755";
        user = "matrix-synapse";
        group = "matrix-synapse";
      };
    };
  };
}
