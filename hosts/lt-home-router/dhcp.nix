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

      # netboot.xyz ships one image per firmware architecture, selected by the
      # client architecture in option 93. Each class sets both the BOOTP file
      # field and option 67 because firmware differs in which one it reads; the
      # TFTP server address stays per subnet through next-server. Architectures
      # without a netboot.xyz image (32-bit x86 UEFI, ARM32) get no boot file.
      client-classes = [
        {
          name = "pxe-bios";
          test = "option[93].hex == 0x0000";
          boot-file-name = "netboot.xyz.kpxe";
          option-data = [
            {
              name = "boot-file-name";
              data = "netboot.xyz.kpxe";
            }
          ];
        }
        {
          name = "pxe-uefi-x86";
          test = "option[93].hex == 0x0006 or option[93].hex == 0x0007 or option[93].hex == 0x0009";
          boot-file-name = "netboot.xyz.efi";
          option-data = [
            {
              name = "boot-file-name";
              data = "netboot.xyz.efi";
            }
          ];
        }
        {
          name = "pxe-uefi-arm64";
          test = "option[93].hex == 0x000b";
          boot-file-name = "netboot.xyz-arm64.efi";
          option-data = [
            {
              name = "boot-file-name";
              data = "netboot.xyz-arm64.efi";
            }
          ];
        }
      ];

      subnet4 = [
        {
          id = 1;
          subnet = "192.168.0.0/24";
          interface = "eth0";
          next-server = "192.168.0.1";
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
          next-server = "192.168.1.1";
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
          next-server = "192.168.5.1";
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
          next-server = "192.168.2.1";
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
          next-server = "192.168.3.1";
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

      # UEFI firmware reports its architecture in option 61 (RFC 5970). Subnet
      # option data outranks class option data, so the per-subnet bootfile-url
      # entries are class-tagged below instead of declaring the value here.
      client-classes = [
        {
          name = "pxe-uefi-arm64";
          test = "option[61].hex == 0x000b";
        }
      ];

      # IPv6 PXE has no siaddr equivalent: RFC 5970 ships the boot file as a
      # URL, and firmware does not always list it in the option request list,
      # so each subnet sends it unconditionally.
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
            {
              name = "bootfile-url";
              data = "tftp://[2001:470:e997::1]/netboot.xyz-arm64.efi";
              always-send = true;
              client-classes = [ "pxe-uefi-arm64" ];
            }
            {
              name = "bootfile-url";
              data = "tftp://[2001:470:e997::1]/netboot.xyz.efi";
              always-send = true;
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
            {
              name = "bootfile-url";
              data = "tftp://[2001:470:e997:1::1]/netboot.xyz-arm64.efi";
              always-send = true;
              client-classes = [ "pxe-uefi-arm64" ];
            }
            {
              name = "bootfile-url";
              data = "tftp://[2001:470:e997:1::1]/netboot.xyz.efi";
              always-send = true;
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
            {
              name = "bootfile-url";
              data = "tftp://[2001:470:e997:5::1]/netboot.xyz-arm64.efi";
              always-send = true;
              client-classes = [ "pxe-uefi-arm64" ];
            }
            {
              name = "bootfile-url";
              data = "tftp://[2001:470:e997:5::1]/netboot.xyz.efi";
              always-send = true;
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
            {
              name = "bootfile-url";
              data = "tftp://[2001:470:e997:2::1]/netboot.xyz-arm64.efi";
              always-send = true;
              client-classes = [ "pxe-uefi-arm64" ];
            }
            {
              name = "bootfile-url";
              data = "tftp://[2001:470:e997:2::1]/netboot.xyz.efi";
              always-send = true;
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
            {
              name = "bootfile-url";
              data = "tftp://[2001:470:e997:3::1]/netboot.xyz-arm64.efi";
              always-send = true;
              client-classes = [ "pxe-uefi-arm64" ];
            }
            {
              name = "bootfile-url";
              data = "tftp://[2001:470:e997:3::1]/netboot.xyz.efi";
              always-send = true;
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
