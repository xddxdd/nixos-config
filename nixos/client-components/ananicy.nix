{ pkgs, ... }:
{
  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
    # 上游的 realtime workaround 会把实时进程的 pid 写进 /sys/fs/cgroup/cgroup.procs，
    # 即把进程移出所属 unit 的 cgroup 挪到根 cgroup，systemd 之后不再统计/管理它。
    # umbriel 通过 /proc/self/cgroup 反查自己的 unit 来创建应用的 transient scope，
    # 被挪走后反查失败，所有 spawn 类快捷键（Mod、Mod+Space 启动器、截图等）直接中止。
    settings.cgroup_realtime_workaround = false;
    extraRules = [
      {
        name = "audacious";
        sched = "fifo";
        rtprio = 99;
        ioclass = "realtime";
      }
      {
        name = "pipewire";
        sched = "fifo";
        rtprio = 99;
        ioclass = "realtime";
      }
      {
        name = "pipewire-pulse";
        sched = "fifo";
        rtprio = 99;
        ioclass = "realtime";
      }
      {
        name = "fluidsynth";
        sched = "fifo";
        rtprio = 99;
        ioclass = "realtime";
      }
    ];
  };
}
