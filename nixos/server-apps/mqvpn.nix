{
  LT,
  lib,
  pkgs,
  ...
}:
let
  tunName = "mqvpn0";
  # Must stay inside RFC 1918 space so the masquerade preset NATs it out.
  subnet = "10.213.0.0/24";
  stateDir = "/var/lib/mqvpn";
  configFile = "/run/mqvpn/server.conf";

  # Upstream generates the certificate and PSK on first install; the PSK
  # cannot live in the store, so only the settings are fixed here and the
  # setup unit fills in the key.
  serverConf = ''
    [Interface]
    Listen = 0.0.0.0:${LT.portStr.MQVPN}
    Subnet = ${subnet}
    TunName = ${tunName}
    LogLevel = info

    [TLS]
    Cert = ${stateDir}/server.crt
    Key = ${stateDir}/server.key

    [Auth]
    Key = @AUTH_KEY@
    MaxClients = 8

    [Multipath]
    Scheduler = wlb
    AllowClientScheduler = true

    [Hybrid]
    Enabled = true

    [Reorder]
    Enabled = true
  '';

  serverConfTemplate = pkgs.writeText "mqvpn-server.conf.in" serverConf;

  setup = pkgs.writeShellApplication {
    name = "mqvpn-server-setup";
    runtimeInputs = with pkgs; [
      coreutils
      mqvpn
      openssl
    ];
    text = ''
      umask 077
      state=${stateDir}

      # Clients pin this certificate's public key, so it must survive reboots
      # and stay stable; only recreate it when the pair is incomplete.
      if ! [ -s "$state/server.crt" ] || ! [ -s "$state/server.key" ]; then
        rm -f "$state/server.crt" "$state/server.key"
        openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
          -sha256 -days 3650 -nodes -subj "/CN=mqvpn" \
          -keyout "$state/server.key" -out "$state/server.crt"
      fi

      if ! [ -s "$state/psk" ]; then
        mqvpn --genkey > "$state/psk"
      fi

      # Substitute the key by reading it into the shell instead of passing it
      # through a command line, where auditd would record it.
      tmp=$(mktemp /run/mqvpn/server.conf.XXXXXX)
      while IFS= read -r line; do
        if [ "$line" = "Key = @AUTH_KEY@" ]; then
          printf 'Key = %s\n' "$(cat "$state/psk")"
        else
          printf '%s\n' "$line"
        fi
      done < ${serverConfTemplate} > "$tmp"
      mv "$tmp" ${configFile}
    '';
  };
in
lib.mkIf (LT.this.hasTag LT.tags.cn-accel) {
  # IPv4 forwarding is already forced fleet-wide by minimal-components/networking.nix.
  boot.availableKernelModules = [ "tun" ];

  # The daemon sets accept_local on mqvpn0 itself, but the hardening preset's
  # ProtectKernelTunables blocks that /proc/sys write. Without it the kernel
  # drops ICMP errors for forwarded packets, breaking PMTUD inside the tunnel.
  # This is the host-side setting upstream documents for that case.
  boot.kernel.sysctl."net.ipv4.conf.all.accept_local" = true;

  environment.systemPackages = [
    (pkgs.writeShellScriptBin "mqvpn-show-link" ''
      exec ${pkgs.mqvpn}/bin/mqvpn --show-link --config ${configFile} "$@"
    '')
  ];

  systemd.services.mqvpn-server = {
    description = "mqvpn multipath QUIC VPN server";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    serviceConfig = {
      ExecStartPre = lib.getExe setup;
      ExecStart = "${pkgs.mqvpn}/bin/mqvpn --config ${configFile}";
      StateDirectory = "mqvpn";
      StateDirectoryMode = "0700";
      RuntimeDirectory = "mqvpn";
      RuntimeDirectoryMode = "0700";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  # Game-acceleration clients arrive on mqvpn0 with addresses inside the tunnel
  # subnet, so they get their own zone ahead of LAN and may reach only the WAN.
  lantian.firewall.zones = {
    MQVPN = {
      priority = 15;
      interfaces = [ tunName ];
      interfaceWildcard = false;
      inputPolicy = "reject";
      allowEphemeral = false;
      forwardTo = [ "WAN" ];
    };
    WAN.udpPorts."${LT.portStr.MQVPN}".type = "local";
  };

  # Hardening preset for services managing host networking. Confinement stays
  # off: the unit creates a TUN device, rewrites routes over netlink and reads
  # its certificate and PSK outside the chroot's store closure.
  lantian.harden."mqvpn-server" = {
    enable = "network";
    enableConfinement = false;
    enableTripwire = true;
  };
}
