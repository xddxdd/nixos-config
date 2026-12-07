{
  config,
  pkgs,
  lib,
  utils,
  LT,
  ...
}:
let
  gwmp-mux = pkgs.nur-xddxdd.gwmp-mux.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace src/gwmp_mux.rs \
        --replace-fail "[0, 0, 0, 0]" "[127, 0, 0, 1]"
    '';
  });

  sx1302Hal = pkgs.nur-xddxdd.sx1302-hal.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ../../../patches/sx1302-hal-quiet-logging.patch ];
    postPatch = (old.postPatch or "") + ''
      find . -type f -exec sed -i 's#system("./reset_lgw.sh#system("reset_lgw.sh#g' {} \;
    '';
  });

  sx1302ServerConfig = {
    "gateway_ID" = {
      _secret = config.sops.secrets.lora-euid.path;
    };
    "server_address" = "127.0.0.1";
    "serv_port_up" = 1681;
    "serv_port_down" = 1681;
  };

  sx1302HalConfig = {
    "gateway_conf" = sx1302ServerConfig // {
      "servers" = [
        (
          sx1302ServerConfig
          // {
            "serv_enabled" = true;
          }
        )
      ];

      "gps_i2c_path" = "/dev/i2c-1";
      # adjust the following parameters for your network
      "keepalive_interval" = 10;
      "stat_interval" = 30;
      "push_timeout_ms" = 100;
      # forward only valid packets
      "forward_crc_valid" = true;
      "forward_crc_error" = false;
      "forward_crc_disabled" = false;
    };
  };

  # reset_lgw.sh modified according to https://github.com/Lora-net/sx1302_hal/issues/67
  resetLgw = pkgs.linkFarm "reset-lgw" {
    "bin/reset_lgw.sh" = ./reset_lgw.sh;
  };

  jqSecrets = utils.genJqSecretsReplacement {
    loadCredential = true;
  } sx1302HalConfig "local_conf.json";
in
{
  sops.secrets.lora-euid.sopsFile = LT.secret "lora.yaml";

  systemd.services.lora-gwmp-mux = {
    description = "LoRa GWMP Mux";
    wantedBy = [ "multi-user.target" ];

    script = ''
      set -euo pipefail
      TTN_IP=$(${lib.getExe' pkgs.dnsutils "dig"} +short nam1.cloud.thethings.network | ${lib.getExe' pkgs.coreutils "head"} -n1)

      # log-level 是位置参数，必须放在 --client 前：--client 可变长，会吞掉后面的位置参数。
      # 默认 info 会把每个 uplink/downlink/stat 都打一行。
      ${lib.getExe' pkgs.coreutils "sleep"} infinity | ${lib.getExe' gwmp-mux "gwmp-mux"} \
        warning \
        --host 1681 \
        --client $TTN_IP:1700
    '';

    serviceConfig = {
      Type = "simple";
      Restart = "always";
      RestartSec = "3";
    };
  };

  lantian.harden.lora-gwmp-mux = {
    enable = true;
    enableTripwire = true;
  };

  systemd.services.lora-sx1302-hal = {
    description = "LoRa SX1302 HAL";
    wantedBy = [ "multi-user.target" ];

    path = [
      resetLgw
      pkgs.bash
      pkgs.libgpiod
    ];

    preStart = jqSecrets.script;

    serviceConfig = {
      Type = "simple";
      Restart = "always";
      RestartSec = "3";
      # Needs SPI/i2c device access; plain values to beat the confinement
      # module's mkDefault
      PrivateDevices = false;
      PrivateUsers = false;
      ProtectKernelTunables = false;
      ExecStart = "${lib.getExe' sx1302Hal "lora_pkt_fwd"} -c ${sx1302Hal}/conf/global_conf.json.sx1250.US915";
      RuntimeDirectory = "sx1302-hal";
      WorkingDirectory = "/run/sx1302-hal";
      LoadCredential = jqSecrets.credentials;
      BindReadOnlyPaths = [
        "${lib.getExe' pkgs.coreutils "env"}:/usr/bin/env"
      ];
    };
  };

  lantian.harden."lora-sx1302-hal".enable = "network";

  systemd.services.lora-watchdog = {
    description = "LoRa Watchdog";
    wantedBy = [ "multi-user.target" ];

    path = [
      pkgs.nettools
      config.systemd.package
    ];

    script = ''
      for i in $(${lib.getExe' pkgs.coreutils "seq"} 1 5); do
        if netstat -anp | ${lib.getExe pkgs.gnugrep} gwmp-mux | ${lib.getExe pkgs.gnugrep} ESTABLISHED >/dev/null; then
          exit 0
        else
          ${lib.getExe' pkgs.coreutils "sleep"} 60
        fi
      done

      systemctl restart lora-sx1302-hal.service lora-gwmp-mux.service
    '';

    serviceConfig = {
      Type = "simple";
      Restart = "no";
      # netstat scans host-wide /proc/net
      ProcSubset = "all";
      ProtectProc = "default";
      # netstat must identify the host mux process, outside a private user namespace.
      PrivateUsers = false;
      # systemctl checks sd_booted() before connecting to the private manager bus.
      BindReadOnlyPaths = [
        "/run/systemd/system"
        "/run/systemd/private"
      ];
    };
  };

  lantian.harden."lora-watchdog" = {
    enable = true;
    # 看门狗需要真实 systemctl 重启网关，不能把 systemd 放在诱饵 PATH 前面。
    enableTripwire = false;
  };

  systemd.timers.lora-watchdog = {
    wantedBy = [ "timers.target" ];
    partOf = [ "lora-watchdog.service" ];
    timerConfig = {
      OnCalendar = "minutely";
      Persistent = true;
      Unit = "lora-watchdog.service";
    };
  };
}
