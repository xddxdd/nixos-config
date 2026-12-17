{ lib, ... }:
{
  services.tayga = {
    enable = true;
    ipv4 = {
      router = {
        address = "192.0.2.1";
      };
      pool = {
        address = "192.0.2.0";
        prefixLength = 24;
      };
    };
    ipv6 = {
      router = {
        address = "64:ff9b::1";
      };
      pool = {
        address = "64:ff9b::";
        prefixLength = 96;
      };
    };
    settings = {
      ipv4-addr = "192.0.2.0";
      ipv6-addr = "2001:470:e997::1";
    };
  };

  # nixpkgs tayga module only uses DynamicUser; confinement chroot + user
  # namespace makes host paths nobody:nogroup (same fix as fluent-bit)
  users.users.tayga = {
    isSystemUser = true;
    group = "tayga";
  };
  users.groups.tayga = { };

  systemd.services.tayga.serviceConfig = {
    RestartSec = "5s";
    DynamicUser = lib.mkForce false;
    User = "tayga";
    Group = "tayga";
    # NAT64 TUN device; tayga creates its own unix datagram socket
    PrivateDevices = false;
    PrivateUsers = lib.mkForce false;
    BindPaths = [ "/var/lib/tayga" ];
    # nixpkgs sets CapabilityBoundingSet = "" for its DynamicUser design, which
    # makes systemd drop the AmbientCapabilities granted by the network preset;
    # tayga then fails TUNSETIFF on /dev/net/tun with EPERM.
    CapabilityBoundingSet = lib.mkForce [
      "CAP_NET_ADMIN"
      "CAP_NET_BIND_SERVICE"
      "CAP_NET_RAW"
    ];
  };
  lantian.harden.tayga = {
    enable = "network";
    enableTripwire = true;
    # Config file is a symlink chain resolved outside the confinement chroot.
    etc."tayga.conf" = true;
  };
}
