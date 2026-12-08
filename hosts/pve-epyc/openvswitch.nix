{
  pkgs,
  lib,
  config,
  ...
}:
let
  interfaces = [
    "enp65s0"
    "enp65s0d1"
  ];
in
{
  virtualisation.vswitch.enable = true;

  systemd.services.ovs-vswitchd.serviceConfig = {
    ExecStart = lib.mkForce ''
      ${config.virtualisation.vswitch.package}/bin/ovs-vswitchd \
      --pidfile=/run/openvswitch/ovs-vswitchd.pid \
      --mlockall \
      --detach
    '';
    Nice = "-20";
  };

  systemd.services.ovsdb-setup = {
    description = "Setup OpenVSwitch database";
    wantedBy = [ "multi-user.target" ];
    after = [ "ovs-vswitchd.service" ];
    requires = [ "ovs-vswitchd.service" ];

    serviceConfig = {
      Type = "oneshot";
      Restart = "on-failure";
      RestartSec = "5";
    };

    path = [
      config.virtualisation.vswitch.package
      pkgs.iproute2
    ];

    script = ''
      ovs-vsctl add-br br0 || true
      ovs-vsctl set Bridge br0 rstp_enable=true || true
    ''
    + (lib.concatMapStringsSep "\n" (n: ''
      ip link set ${n} up
      ovs-vsctl add-port br0 ${n} || true
      ovs-vsctl set Interface ${n} mtu_request=9000 || true
    '') interfaces);
  };

  # NORMAL 泛洪偶尔失效：单播正常，广播/组播到不了主机和 VM，dpctl/dump-flows 里从
  # RSTP Forwarding 端口进来的组播流是 actions:drop。它不是规则（ovs-ofctl 只有
  # priority=0 actions=NORMAL），空 action 来自 xlate_normal_flood() 找不到输出端口；
  # 此时重新翻译仍用同一份 bridge 视图，只有重启 ovs-vswitchd 能重建。
  # 2026-12-08 因此断掉全部 IPv6 与按主机名走的备份隧道，重启恢复。
  systemd.services.ovs-flood-check = {
    description = "Detect and repair broken OVS NORMAL flood translation";
    serviceConfig = {
      Type = "oneshot";
      Restart = "no";
    };
    path = [
      config.virtualisation.vswitch.package
      pkgs.coreutils
      pkgs.gawk
      pkgs.gnused
      pkgs.systemd
    ];
    script = ''
      set -euo pipefail

      BRIDGE=br0
      CHECK_ONLY=0
      if [ "$#" -gt 0 ] && [ "$1" = --check ]; then
        CHECK_ONLY=1
      fi

      die() {
        echo "$*" >&2
        exit 2
      }

      # dpif/show 每行形如 "    enp65s0d1 2/3: (system)"，输出 "<ofport> <dpport>"
      port_pair() {
        ovs-appctl dpif/show |
          awk -v iface="$1" '$1 == iface { split($2, a, "/"); sub(":", "", a[2]); print a[1], a[2]; exit }'
      }

      forwarding_ports() {
        if [ "$(ovs-vsctl get Bridge "$BRIDGE" rstp_enable)" = true ]; then
          ovs-appctl rstp/show "$BRIDGE" | awk '$3 == "Forwarding" { print $1 }'
        else
          ovs-vsctl list-ports "$BRIDGE"
        fi
      }

      # ofproto/trace 的 bridge 形式用 OpenFlow 端口号；trace 本身失败必须报错，
      # 否则空输出会被当成泛洪失效去重启 ovs-vswitchd
      flood_actions() {
        local out
        out=$(ovs-appctl ofproto/trace "$BRIDGE" "in_port=$1,dl_dst=ff:ff:ff:ff:ff:ff,dl_type=0x0806" 2>&1) || return 1
        printf '%s\n' "$out" | sed -n 's/^Datapath actions: *//p' | tail -n 1
      }

      # 从 RSTP Forwarding 端口进来却被丢弃的广播/组播流；这些端口的泛洪至少应含本地口
      find_stale_drops() {
        local out
        out=$(ovs-appctl dpctl/dump-flows) || return 1
        printf '%s\n' "$out" | awk -v ports="$1" '
          BEGIN { n = split(ports, p, " "); for (i = 1; i <= n; i++) fwd[p[i]] = 1 }
          {
            if (!match($0, /in_port\([0-9]+\)/)) next
            if (!(substr($0, RSTART + 8, RLENGTH - 9) in fwd)) next
            if ($0 !~ /actions:drop/) next
            if ($0 ~ /dst=(ff:ff:ff:ff:ff:ff|33:33:)/) print
          }'
      }

      # 打印异常端口，有异常返回 1
      check_translation() {
        local bad=0 p pair of acts
        for p in $1; do
          pair=$(port_pair "$p")
          [ -n "$pair" ] || die "cannot resolve $p"
          read -r of _ <<<"$pair"
          acts=$(flood_actions "$of") || die "ofproto/trace failed on $p"
          case $acts in
            "" | drop*)
              echo "broken flood translation: $p (ofport $of) actions='$acts'" >&2
              bad=1
              ;;
          esac
        done
        return $bad
      }

      ports=$(forwarding_ports)
      [ -n "$ports" ] || die "no forwarding port on $BRIDGE"

      # 翻译检查用 OpenFlow 端口号，dump-flows 匹配用 datapath 端口号
      dplist=""
      for p in $ports; do
        pair=$(port_pair "$p")
        [ -n "$pair" ] || die "cannot resolve $p"
        read -r _ dp <<<"$pair"
        dplist="$dplist$dp "
      done

      translation=0
      check_translation "$ports" || translation=1
      stale=$(find_stale_drops "$dplist") || die "dpctl/dump-flows failed"

      if [ "$translation" -eq 0 ] && [ -z "$stale" ]; then
        echo "$BRIDGE: flood ok"
        exit 0
      fi
      if [ -n "$stale" ]; then
        printf '%s\n' "$stale" | while read -r f; do echo "stale drop flow: $f" >&2; done
      fi
      [ "$translation" -eq 0 ] || echo "translation check failed on $BRIDGE" >&2
      [ "$CHECK_ONLY" -eq 0 ] || exit 1

      # 清流只在翻译正常、纯缓存脏时有效；否则重新翻译会装回同样的 drop
      if [ -n "$stale" ]; then
        echo "flushing datapath flows" >&2
        ovs-appctl dpctl/del-flows
        sleep 2
        stale=$(find_stale_drops "$dplist") || die "dpctl/dump-flows failed"
      fi

      # 重启会清空 datapath 流，全部转发短暂走慢路径；端口与 VLAN 配置保留
      if [ "$translation" -ne 0 ]; then
        echo "restarting ovs-vswitchd" >&2
        systemctl restart ovs-vswitchd.service || die "ovs-vswitchd restart failed"
        i=0
        while [ "$i" -lt 30 ] && [ "$(systemctl is-active ovs-vswitchd.service)" != active ]; do
          sleep 1
          i=$((i + 1))
        done
        [ "$(systemctl is-active ovs-vswitchd.service)" = active ] || die "ovs-vswitchd did not come back"
        ports=$(forwarding_ports)
        [ -n "$ports" ] || die "no port on $BRIDGE after restart"
        check_translation "$ports" || die "flood still broken after restart"
      fi

      [ -z "$stale" ] || die "drop flows still present after flush"
      echo "$BRIDGE: repaired"
    '';
  };

  systemd.timers.ovs-flood-check = {
    wantedBy = [ "timers.target" ];
    partOf = [ "ovs-flood-check.service" ];
    timerConfig = {
      OnCalendar = "*:0/5";
      AccuracySec = "30s";
      Unit = "ovs-flood-check.service";
    };
  };
}
