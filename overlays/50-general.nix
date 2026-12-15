{ inputs, ... }:
final: prev:
let
  # nur-xddxdd wraps the Strata engine in a symlinkJoin, so the patch lands on the
  # derivation it links and the wrapper is rebuilt around it.
  strataUnwrapped = prev.nur-xddxdd.strata.unwrapped.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ../patches/strata-huihui-abliterated-download.patch
    ];
  });
in
rec {
  # keep-sorted start block=yes
  # attic-server reuses this derivation with a different crate selection.
  attic-client = prev.attic-client.overrideAttrs (
    old:
    prev.lib.optionalAttrs (builtins.elem "--package=attic-client" old.cargoBuildFlags) {
      patches = (old.patches or [ ]) ++ [ ../patches/attic-client-nar-backpressure.patch ];
    }
  );
  calibre = prev.calibre.overrideAttrs (old: {
    # Upstream test_folder_type_map_case fails with FileExistsError on the shared
    # /tmp/.cache/calibre/polish-test directory left by an earlier test in the run.
    doCheck = false;
    patches = (old.patches or [ ]) ++ [ ../patches/calibre-page-count-shutdown.patch ];
  });
  colmena = prev.colmena.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ../patches/colmena-combine-logs-same-node.patch
      ../patches/colmena-verbose-single-node.patch
    ];
  });
  dex-oidc = prev.dex-oidc.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ../patches/dex-glob-match-redirect-uri.patch
      ../patches/dex-skip-approval-screen.patch
    ];
    vendorHash = "sha256-UKNmTziBDj7gJBT6ON9ZpR9Bh5LBtdAdxA4e1uJIcg0=";
    doCheck = false;
  });
  handbrake = prev.handbrake.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.makeWrapper ];
    postFixup = ''
      for F in $out/bin/*; do
        wrapProgram "$F" \
          --suffix LD_LIBRARY_PATH : "/run/opengl-driver/lib"
      done
    '';
  });
  hydra = prev.hydra.overrideAttrs (old: {
    doCheck = false;
    patches = (old.patches or [ ]) ++ [
      ../patches/hydra-protect-private-project.patch
      ../patches/hydra-oidc-optional-nbf.patch
      ../patches/hydra-oidc-allow-unverified-email.patch
      ../patches/hydra-topbar-queue-links.patch
      ../patches/hydra-evaluation-command-timeout.patch
      ../patches/hydra-disable-build-output-downloads.patch
      ../patches/hydra-lazy-influxdb-hostname.patch
    ];
    # The Rust evaluator sits outside the Perl source root the patches apply to. It
    # kills helper processes (declarative jobset preparation, `nix flake metadata`)
    # after 10 minutes; locking a large flake regularly outlasts that.
    postPatch = (old.postPatch or "") + ''
      substituteInPlace ../hydra-evaluator/src/main.rs \
        --replace-fail 'Duration::from_mins(10)' 'Duration::from_hours(1)'
    '';
  });
  # Systemd socket activation support, from https://github.com/esnet/iperf/pull/1171
  iperf3 = prev.iperf3.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ../patches/iperf3-socket-activation.patch ];
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.autoreconfHook ];
    buildInputs = (old.buildInputs or [ ]) ++ [ final.systemdMinimal ];
  });
  knot-dns = prev.knot-dns.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ../patches/knot-disable-semantic-check.patch ];
    doCheck = false;
  });
  # bdecode keeps the buffer offset in 29 bits, so libtorrent rejects any
  # bencoded buffer of 512 MiB or more; resume data of large v2 torrents passes
  # that and qBittorrent then drops the torrent on startup (arvidn/libtorrent#8012).
  libtorrent-rasterbar = prev.libtorrent-rasterbar.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ../patches/libtorrent-bdecode-32bit-offset.patch ];
  });
  matrix-synapse = prev.matrix-synapse.override { inherit matrix-synapse-unwrapped; };
  matrix-synapse-unwrapped = prev.matrix-synapse-unwrapped.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ../patches/matrix-synapse-listen-unix.patch
      ../patches/matrix-synapse-dns-ephemeral-source.patch
    ];
    doCheck = false;
    doInstallCheck = false;
  });
  mpv-unwrapped = prev.mpv-unwrapped.override {
    ffmpeg =
      if final.stdenv.hostPlatform.isx86_64 then
        final.callPackage (inputs.secrets + "/pkgs/b6cdd51f4ca52153") { }
      else
        final.ffmpeg;
  };
  netavark = prev.netavark.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ../patches/netavark-disable-conntrack.patch ];
    doCheck = false;
  });
  nur-xddxdd = prev.nur-xddxdd // {
    strata = prev.nur-xddxdd.strata.overrideAttrs (old: {
      paths = [ strataUnwrapped ];
      passthru = (old.passthru or { }) // {
        unwrapped = strataUnwrapped;
      };
    });
  };
  obs-studio-plugins = prev.obs-studio-plugins // {
    obs-noise = prev.obs-studio-plugins.obs-noise.overrideAttrs (old: {
      # GCC 15 diagnoses a discarded const qualifier and the OBS plugin helper
      # adds -Werror
      NIX_CFLAGS_COMPILE = (old.NIX_CFLAGS_COMPILE or "") + " -Wno-error=discarded-qualifiers";
    });
  };
  # 2026.11-RC1 (nixpkgs PR #593792, merged 2026-11-26) segfaults in every test that
  # renders offscreen, both here and on Hydra (build 355689507, same version). The
  # previous 2021.01 revision passed its suite. Drop the suite until upstream fixes it.
  openscad-unstable = prev.openscad-unstable.overrideAttrs (_: {
    doCheck = false;
  });
  phpWithExtensions = prev.php.withExtensions (
    { enabled, all }:
    with all;
    enabled
    ++ [
      apcu
      bz2
      ctype
      curl
      dom
      exif
      ffi
      ftp
      gd
      gettext
      gmp
      iconv
      imagick
      maxminddb
      mbstring
      memcached
      mysqli
      mysqlnd
      openssl
      pdo
      pdo_mysql
      pdo_pgsql
      pdo_sqlite
      pgsql
      protobuf
      readline
      redis
      sockets
      sodium
      sqlite3
      xml
      yaml
      zip
      zlib
    ]
  );
  prismlauncher = prev.prismlauncher.override {
    jdks =
      (with final; [
        openjdk8
        openjdk11
        openjdk17
      ])
      ++ (with final.nur-xddxdd.openj9-ibm-semeru; [
        jdk-bin-11
        jdk-bin-17
        jdk-bin-8
      ]);
  };
  # No python either: the search engine is the last exec path the patches leave in.
  qbittorrent = (prev.qbittorrent.override { trackerSearch = false; }).overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ../patches/qbittorrent-disable-run-external-program.patch
      ../patches/qbittorrent-disable-python.patch
    ];
    cmakeFlags = (old.cmakeFlags or [ ]) ++ [ "-DPLUGINS=OFF" ];
  });
  # Built from the overlaid qbittorrent derivation but with its own source, so
  # the patches have to be replaced instead of appended.
  qbittorrent-enhanced = prev.qbittorrent-enhanced.overrideAttrs (_old: {
    patches = [
      ../patches/qbittorrent-enhanced-disable-run-external-program.patch
      ../patches/qbittorrent-enhanced-disable-python.patch
    ];
  });
  sonarr = prev.sonarr.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ../patches/sonarr-chinese-numbering.patch ];
  });
  yt-dlp = prev.yt-dlp.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      # Modified from https://github.com/yt-dlp/yt-dlp/issues/14498#issuecomment-3391106164
      ../patches/yt-dlp-replace-bilibili-hostname.patch
    ];
  });
  zerotierone = prev.zerotierone.override {
    enableUnfree = true;
  };
  # keep-sorted end
}
