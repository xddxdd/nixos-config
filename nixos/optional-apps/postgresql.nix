{
  pkgs,
  lib,
  LT,
  config,
  ...
}:
let
  isBtrfsOrVirtiofsRoot = builtins.elem (config.fileSystems."/nix".fsType or "") [
    "btrfs"
    "virtiofs"
  ];
  isBtrfsRoot = (config.fileSystems."/nix".fsType or "") == "btrfs";
in
{
  services.postgresql = {
    enable = true;
    enableJIT = true;
    package = pkgs.postgresql_18_jit;
    extensions =
      ps: with ps; [
        pgvector
        vectorchord
      ];
    authentication = ''
      host all all 198.18.0.0/15 md5
      host all all fdbc:f9dc:67ad::/48 md5
    '';
    settings = {
      listen_addresses = lib.mkForce (
        lib.concatStringsSep ", " [
          "127.0.0.1"
          "::1"
          LT.this.ltnet.IPv4
          LT.this.ltnet.IPv6
        ]
      );
      max_connections = "1000";
      io_method = "io_uring";
      idle_in_transaction_session_timeout = "0";
      idle_session_timeout = "0";
    }
    // (lib.optionalAttrs isBtrfsOrVirtiofsRoot {
      wal_init_zero = "off";
      wal_recycle = "off";
    })
    // (lib.optionalAttrs isBtrfsRoot {
      # CoW filesystems never overwrite a page in place, so a crash cannot leave
      # a torn page on disk and the WAL does not need full-page images.
      full_page_writes = "off";
    });
  };

  systemd.services.postgresql.serviceConfig = {
    TimeoutStartSec = "900";
    LimitMEMLOCK = "infinity";
    LimitNOFILE = "1048576";
    RestartSec = "5s";
    # Keep consumers' bound socket-directory inode valid across stops and restarts.
    RuntimeDirectoryPreserve = true;
    # Postgres resolves peer-socket credentials with host uid→name mapping;
    # a user namespace would make that unmapped and break peer auth
    PrivateUsers = false;
    # chroot's tmpfs root is ephemeral; bind data dir + unix socket through;
    # the socket is accessed by exporters and apps outside the chroot
    BindPaths = [
      "/var/lib/postgresql"
      "/run/postgresql"
    ];
  };
  # full_page_writes = off holds only while the data directory keeps CoW:
  # nodatacow (chattr +C) turns writes back into in-place overwrites, which
  # brings torn pages back.
  systemd.services.postgresql.preStart = lib.mkIf isBtrfsRoot (
    lib.mkAfter ''
      pgDataFsType="$(${pkgs.coreutils}/bin/stat -f -c %T -- "$PGDATA")"
      if [[ "$pgDataFsType" != btrfs ]]; then
        echo "postgresql: $PGDATA is on $pgDataFsType, but full_page_writes = off requires btrfs" >&2
        exit 1
      fi
      pgDataAttrs="$(${pkgs.e2fsprogs}/bin/lsattr -d -- "$PGDATA")"
      if [[ "''${pgDataAttrs%%[[:space:]]*}" == *C* ]]; then
        echo "postgresql: nodatacow is set on $PGDATA, but full_page_writes = off requires CoW" >&2
        exit 1
      fi
    ''
  );

  systemd.services.postgresql-setup.postStart = ''
    if [[ -f "${config.services.postgresql.dataDir}/standby.signal" ]]; then
      exit 0
    fi
  ''
  +
    lib.concatMapStrings
      (database: ''
        psql -tAc 'ALTER DATABASE "${database}" REFRESH COLLATION VERSION'
      '')
      (
        [
          "postgres"
          "template1"
        ]
        ++ config.services.postgresql.ensureDatabases
      );

  lantian.harden.postgresql = {
    enable = true;
    # Peer auth resolves peer uid→name via nss files.
    passwd = true;
  };

  services.prometheus.exporters.postgres = {
    enable = true;
    port = LT.port.Prometheus.PostgresExporter;
    listenAddress = LT.this.ltnet.IPv4;
    runAsLocalSuperUser = true;
  };

  systemd.services."prometheus-postgres-exporter" = {
    # A same-UID exporter thread can reuse a stale postmaster PID after boot.
    # Stop it before PostgreSQL restarts, and start it only after PostgreSQL is ready.
    requires = [ "postgresql.service" ];
    partOf = [ "postgresql.service" ];
    serviceConfig = {
      RestartSec = "5s";
      ProcSubset = "all";
      ProtectProc = "default";
    };
  };
  lantian.harden.prometheus-postgres-exporter = {
    enable = true;
    enableTripwire = true;
    postgresql = true;
  };

  lantian.firewall.zones = {
    LTNET.tcpPorts = {
      "${LT.portStr.PostgreSQL}".type = "local";
      "${LT.portStr.Prometheus.PostgresExporter}".type = "local";
    };
  };
}
