{
  pkgs,
  config,
  LT,
  lib,
  ...
}:
{
  # The BT declaration port must be reachable from WAN
  lantian.firewall.zones = {
    WAN.tcpPorts."${LT.forwardPortStr.qBitTorrent}".type = "local";
    WAN.udpPorts."${LT.forwardPortStr.qBitTorrent}".type = "local";
  };

  services.qbittorrent = {
    enable = true;
    package = pkgs.qbittorrent-enhanced-nox;
    user = "lantian";
    group = "users";
    profileDir = "/var/lib/qbittorrent";
    webuiPort = LT.port.qBitTorrent.WebUI;
    torrentingPort = LT.forwardPort.qBitTorrent;
    extraArgs = [
      "--confirm-legal-notice"
    ];
  };

  systemd.services.qbittorrent.preStart = ''
    ${pkgs.coreutils}/bin/rm -f -- /var/lib/qbittorrent/qBittorrent/config/lockfile

    # qBittorrent only persists preferences that were explicitly set, so these two
    # have to be put back into the file before every start: Posix disk I/O instead
    # of libtorrent's default mmap, and a single SQLite resume store instead of one
    # file per torrent.
    # Known limit: resume data for v2/hybrid torrents carries libtorrent's per-node
    # hash tree, 871 MB for the 329 GB model torrent here, which libtorrent 2.1.3
    # cannot read back ("bencoded item count limit exceeded", qBittorrent#25545,
    # libtorrent#8012). Such torrents are dropped on restart whichever storage type
    # is used, and have to be re-added and rechecked.
    conf=/var/lib/qbittorrent/qBittorrent/config/qBittorrent.conf
    if [ -f "$conf" ]; then
      ${pkgs.gawk}/bin/awk '
        BEGIN {
          want["Session\\DiskIOType"] = "Posix"
          want["Session\\ResumeDataStorageType"] = "SQLite"
        }
        FNR == NR {
          for (key in want)
            if (index($0, key "=") == 1)
              present[key] = 1
          next
        }
        /^\[.*\]$/ {
          print
          if ($0 == "[BitTorrent]")
            for (key in want)
              if (!(key in present)) {
                print key "=" want[key]
                present[key] = 1
              }
          next
        }
        {
          for (key in want)
            if (index($0, key "=") == 1) {
              print key "=" want[key]
              next
            }
          print
        }
      ' "$conf" "$conf" > "$conf.tmp"
      if [ -s "$conf.tmp" ]; then
        ${pkgs.coreutils}/bin/cat "$conf.tmp" > "$conf"
      fi
      ${pkgs.coreutils}/bin/rm -f -- "$conf.tmp"
    fi
  '';

  systemd.services.qbittorrent.serviceConfig = {
    Restart = "always";
    RestartSec = "5";
    UMask = "0002";
    LimitNOFILE = 1048576;
    IOSchedulingClass = "idle";
    IOSchedulingPriority = "7";
    MemoryDenyWriteExecute = lib.mkForce false;
  };

  lantian.harden.qbittorrent.etc = {
    hosts = lib.mkDefault true;
    "ssl/certs/ca-certificates.crt" = lib.mkDefault true;
    "ssl/certs/ca-bundle.crt" =
      lib.mkDefault
        config.environment.etc."ssl/certs/ca-certificates.crt".source;
  };

  lantian.localVhosts.bt = {
    locations = {
      "/" = {
        allowCORS = true;
        proxyPass = "http://127.0.0.1:${LT.portStr.qBitTorrent.WebUI}";
      };
    };
  };

}
