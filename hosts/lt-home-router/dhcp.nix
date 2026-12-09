{
  LT,
  lib,
  inputs,
  ...
}:
let
  reservations = import (inputs.secrets + "/dhcp-reservations.nix");
in
{
  # Explicit user instead of relying on the nixpkgs module's DynamicUser
  users.users.kea = {
    isSystemUser = true;
    group = "kea";
  };
  users.groups.kea = { };

  # DHCPv6 (547) binds wildcard v6; LAN-only by policy
  lantian.firewall.zones = {
    LAN.udpPorts."${LT.portStr.DHCPv6.Server}".type = "local";
    VLAN1.udpPorts."${LT.portStr.DHCPv6.Server}".type = "local";
    VLAN2.udpPorts."${LT.portStr.DHCPv6.Server}".type = "local";
    VLAN3.udpPorts."${LT.portStr.DHCPv6.Server}".type = "local";
    VLAN5.udpPorts."${LT.portStr.DHCPv6.Server}".type = "local";
  };

  services.kea.dhcp4 = {
    enable = true;
    settings = {
      interfaces-config = {
        interfaces = [
          "eth0/192.168.0.1"
          "eth0.1/192.168.1.1"
          "eth0.2/192.168.2.1"
          "eth0.3/192.168.3.1"
          "eth0.5/192.168.5.1"
        ];
        dhcp-socket-type = "raw";
      };
      lease-database = {
        name = "/var/lib/kea/dhcp4.leases";
        persist = true;
        type = "memfile";
      };

      rebind-timer = 3600 * 6;
      renew-timer = 3600 * 3;
      valid-lifetime = 3600 * 12;

      subnet4 = [
        {
          id = 1;
          subnet = "192.168.0.0/24";
          interface = "eth0";
          pools = [
            { pool = "192.168.0.100 - 192.168.0.249"; }
          ];
          option-data = [
            {
              name = "routers";
              data = "192.168.0.1";
            }
            {
              name = "domain-name-servers";
              data = "192.168.0.1";
            }
            {
              name = "ntp-servers";
              data = "192.168.0.1";
            }
          ];
          reservations = reservations.vlan0;
        }
        {
          id = 2;
          subnet = "192.168.1.0/24";
          interface = "eth0";
          pools = [
            { pool = "192.168.1.100 - 192.168.1.249"; }
          ];
          option-data = [
            {
              name = "routers";
              data = "192.168.1.1";
            }
            {
              name = "domain-name-servers";
              data = "192.168.1.1";
            }
            {
              name = "ntp-servers";
              data = "192.168.1.1";
            }
          ];
        }
        {
          id = 3;
          subnet = "192.168.5.0/24";
          interface = "eth0";
          pools = [
            { pool = "192.168.5.100 - 192.168.5.249"; }
          ];
          option-data = [
            {
              name = "routers";
              data = "192.168.5.1";
            }
            {
              name = "domain-name-servers";
              data = "192.168.5.1";
            }
            {
              name = "ntp-servers";
              data = "192.168.5.1";
            }
          ];
          reservations = reservations.vlan5;
        }
        {
          id = 4;
          subnet = "192.168.2.0/24";
          interface = "eth0";
          pools = [
            { pool = "192.168.2.100 - 192.168.2.249"; }
          ];
          option-data = [
            {
              name = "routers";
              data = "192.168.2.1";
            }
            {
              name = "domain-name-servers";
              data = "192.168.2.1";
            }
            {
              name = "ntp-servers";
              data = "192.168.2.1";
            }
          ];
        }
        {
          id = 5;
          subnet = "192.168.3.0/24";
          interface = "eth0";
          pools = [
            { pool = "192.168.3.100 - 192.168.3.249"; }
          ];
          option-data = [
            {
              name = "routers";
              data = "192.168.3.1";
            }
            {
              name = "domain-name-servers";
              data = "192.168.3.1";
            }
            {
              name = "ntp-servers";
              data = "192.168.3.1";
            }
          ];
        }
      ];
    };
  };

  services.kea.dhcp6 = {
    enable = true;
    settings = {
      interfaces-config = {
        interfaces = [
          "eth0/2001:470:e997::1"
          "eth0.1/2001:470:e997:1::1"
          "eth0.2/2001:470:e997:2::1"
          "eth0.3/2001:470:e997:3::1"
          "eth0.5/2001:470:e997:5::1"
        ];
      };
      lease-database = {
        name = "/var/lib/kea/dhcp6.leases";
        persist = true;
        type = "memfile";
      };

      rebind-timer = 3600 * 6;
      renew-timer = 3600 * 3;
      valid-lifetime = 3600 * 12;

      subnet6 = [
        {
          id = 1;
          subnet = "2001:470:e997::/64";
          interface = "eth0";
          pools = [
            { pool = "2001:470:e997::ff00 - 2001:470:e997::ffff"; }
          ];
          option-data = [
            {
              name = "dns-servers";
              data = "2001:470:e997::1";
            }
            {
              name = "sntp-servers";
              data = "2001:470:e997::1";
            }
          ];
        }
        {
          id = 2;
          subnet = "2001:470:e997:1::/64";
          interface = "eth0.1";
          pools = [
            { pool = "2001:470:e997:1::ff00 - 2001:470:e997:1::ffff"; }
          ];
          option-data = [
            {
              name = "dns-servers";
              data = "2001:470:e997:1::1";
            }
            {
              name = "sntp-servers";
              data = "2001:470:e997:1::1";
            }
          ];
        }
        {
          id = 3;
          subnet = "2001:470:e997:5::/64";
          interface = "eth0.5";
          pools = [
            { pool = "2001:470:e997:5::ff00 - 2001:470:e997:5::ffff"; }
          ];
          option-data = [
            {
              name = "dns-servers";
              data = "2001:470:e997:5::1";
            }
            {
              name = "sntp-servers";
              data = "2001:470:e997:5::1";
            }
          ];
        }
        {
          id = 4;
          subnet = "2001:470:e997:2::/64";
          interface = "eth0.2";
          pools = [
            { pool = "2001:470:e997:2::ff00 - 2001:470:e997:2::ffff"; }
          ];
          option-data = [
            {
              name = "dns-servers";
              data = "2001:470:e997:2::1";
            }
            {
              name = "sntp-servers";
              data = "2001:470:e997:2::1";
            }
          ];
        }
        {
          id = 5;
          subnet = "2001:470:e997:3::/64";
          interface = "eth0.3";
          pools = [
            { pool = "2001:470:e997:3::ff00 - 2001:470:e997:3::ffff"; }
          ];
          option-data = [
            {
              name = "dns-servers";
              data = "2001:470:e997:3::1";
            }
            {
              name = "sntp-servers";
              data = "2001:470:e997:3::1";
            }
          ];
        }
      ];
    };
  };

  systemd.services.kea-dhcp4-server.serviceConfig = {
    Restart = lib.mkForce "always";
    RestartSec = 3;
    DynamicUser = lib.mkForce false;
    PrivateUsers = false;
    BindPaths = [
      "/var/lib/kea"
      "/run/kea"
    ];
    RestrictAddressFamilies = [
      "AF_UNIX"
      "AF_INET"
      "AF_INET6"
      "AF_NETLINK"
      "AF_PACKET"
    ];
  };
  environment.etc."kea/dhcp4-server.conf".mode = "0444";
  lantian.harden.kea-dhcp4-server = {
    enable = "network";
    enableTripwire = true;
    etc.kea = true;
  };
  systemd.services.kea-dhcp6-server.serviceConfig = {
    Restart = lib.mkForce "always";
    RestartSec = 3;
    DynamicUser = lib.mkForce false;
    PrivateUsers = false;
    BindPaths = [
      "/var/lib/kea"
      "/run/kea"
    ];
    RestrictAddressFamilies = [
      "AF_UNIX"
      "AF_INET"
      "AF_INET6"
      "AF_NETLINK"
      "AF_PACKET"
    ];
  };
  environment.etc."kea/dhcp6-server.conf".mode = "0444";
  lantian.harden.kea-dhcp6-server = {
    enable = "network";
    enableTripwire = true;
    etc.kea = true;
  };
}
