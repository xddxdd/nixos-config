{ ... }:
{
  imports = [
    ../../nixos/server.nix

    ./hardware-configuration.nix

    ../../nixos/common-apps/nginx

    ../../nixos/optional-apps/adblock-proxy/v6.nix
    ../../nixos/optional-apps/archiveteam.nix
    ../../nixos/optional-apps/grafana.nix
    ../../nixos/optional-apps/nginx-lab
    ../../nixos/optional-apps/prometheus
    ../../nixos/optional-apps/vaultwarden.nix
  ];

  systemd.network.networks.eth0 = {
    address = [
      "194.32.107.228/24"
      "2a03:94e0:ffff:194:32:107::228/118"
      "2a03:94e0:27ca::1/48"
    ];
    gateway = [
      "194.32.107.1"
      "2a03:94e0:ffff:194:32:107::1"
    ];
    matchConfig.Name = "eth0";
  };

  lantian.firewall.wanARPSubnets = [ "194.32.107.0/24" ];

  lantian.adblockProxyV6 = {
    enable = true;
    ranges = [
      "2a03:94e0:27ca:1::/64"
      "2a03:94e0:27ca:2::/64"
      "2a03:94e0:27ca:3::/64"
      "2a03:94e0:27ca:4::/64"
    ];
    interface = "eth0";
  };
}
