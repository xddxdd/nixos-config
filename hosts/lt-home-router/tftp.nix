{ pkgs, LT, ... }:
let
  # nixpkgs only packages the image for the building platform, so the BIOS and
  # aarch64 UEFI assets of the same release are fetched directly. The version
  # follows pkgs.netbootxyz-efi; when it moves, both hashes must be updated.
  version = pkgs.netbootxyz-efi.version;
  netbootxyzKpxe = pkgs.fetchurl {
    url = "https://github.com/netbootxyz/netboot.xyz/releases/download/${version}/netboot.xyz.kpxe";
    hash = "sha256-eAhpX9u2crNhQXsj3zAYKtYXHUxKAUf0ycqq83FQ3gE=";
  };
  netbootxyzArm64Efi = pkgs.fetchurl {
    url = "https://github.com/netbootxyz/netboot.xyz/releases/download/${version}/netboot.xyz-arm64.efi";
    hash = "sha256-AeW92FU65XVJKGPi+A/iz7Jvtb7wKIO3xG3Cx7v4kRg=";
  };

  # netbootxyz-efi is a single file in the store, so build a real directory
  # tree for the TFTP root instead of handing atftpd a symlink into the store.
  tftpRoot = pkgs.runCommand "netboot-tftp-root" { } ''
    mkdir -p $out
    cp ${pkgs.netbootxyz-efi} $out/netboot.xyz.efi
    cp ${netbootxyzKpxe} $out/netboot.xyz.kpxe
    cp ${netbootxyzArm64Efi} $out/netboot.xyz-arm64.efi
  '';
in
{
  # Dedicated account instead of the shared nobody, which systemd warns about
  # ("Special user nobody configured, this is not safe!").
  users.users.atftpd = {
    isSystemUser = true;
    group = "atftpd";
  };
  users.groups.atftpd = { };

  services.atftpd = {
    enable = true;
    root = tftpRoot;
    # Without an explicit port atftpd resolves the "tftp" service name through
    # /etc/services, which the confinement chroot does not contain.
    extraOptions = [ "--port ${LT.portStr.TFTP}" ];
  };

  lantian.harden.atftpd.enable = "network";

  # atftpd only drops to nobody/nogroup when it starts as root, and that drop
  # needs CAP_SETUID/CAP_SETGID, which the network hardening preset strips.
  # Start it unprivileged instead: port 69 comes from the CAP_NET_BIND_SERVICE
  # ambient capability the preset already grants.
  systemd.services.atftpd.serviceConfig = {
    Restart = "always";
    RestartSec = 3;
    User = "atftpd";
    Group = "atftpd";
    # Binding port 69 for a real uid needs the host user namespace.
    PrivateUsers = false;
  };

  # The boot option handed out by dhcp.nix points at this host on every VLAN.
  lantian.firewall.zones = {
    LAN.udpPorts."${LT.portStr.TFTP}".type = "local";
    VLAN1.udpPorts."${LT.portStr.TFTP}".type = "local";
    VLAN2.udpPorts."${LT.portStr.TFTP}".type = "local";
    VLAN3.udpPorts."${LT.portStr.TFTP}".type = "local";
    VLAN5.udpPorts."${LT.portStr.TFTP}".type = "local";
  };
}
