{
  inputs,
  ...
}:
{
  imports = [
    ../../nixos/server.nix

    (inputs.secrets + "/dn42/colocrossing.nix")
    (inputs.secrets + "/nixos-hidden-module/08c07dd313e04f26")

    ./hardware-configuration.nix

    ../../nixos/common-apps/nginx

    ../../nixos/optional-apps/acme
    ../../nixos/optional-apps/adblock-proxy/v6.nix
    ../../nixos/optional-apps/actual.nix
    ../../nixos/optional-apps/archiveteam.nix
    ../../nixos/optional-apps/attic.nix
    ../../nixos/optional-apps/attic-placeholder.nix
    ../../nixos/optional-apps/bird-lg-go.nix
    ../../nixos/optional-apps/bluesky-pds.nix
    ../../nixos/optional-apps/byparr.nix
    ../../nixos/optional-apps/cliproxyapi.nix
    ../../nixos/optional-apps/crowdsec.nix
    ../../nixos/optional-apps/dex.nix
    ../../nixos/optional-apps/fastpit.nix
    ../../nixos/optional-apps/flapalerted.nix
    ../../nixos/optional-apps/gitea
    ../../nixos/optional-apps/gitea-actions.nix
    ../../nixos/optional-apps/imapfilter.nix
    ../../nixos/optional-apps/matrix-synapse
    ../../nixos/optional-apps/miniflux.nix
    ../../nixos/optional-apps/netbox.nix
    ../../nixos/optional-apps/netns-tnl-buyvm.nix
    ../../nixos/optional-apps/nginx-api.nix
    ../../nixos/optional-apps/oidc-tester.nix
    ../../nixos/optional-apps/plausible.nix
    ../../nixos/optional-apps/pocket-id.nix
    ../../nixos/optional-apps/radicale.nix
    ../../nixos/optional-apps/renovate.nix
    ../../nixos/optional-apps/rsync-server-ci.nix
    ../../nixos/optional-apps/rsync-server-internal.nix
    ../../nixos/optional-apps/syncthing
    ../../nixos/optional-apps/tg-bot-cleaner-bot
    ../../nixos/optional-apps/victorialogs.nix
    ../../nixos/optional-apps/waline
    ../../nixos/optional-apps/wordpress.nix
    ../../nixos/optional-apps/zerotierone-controller.nix

    ../../nixos/optional-cron-jobs/dn42-certificate.nix
  ];

  # Same V2Ray server as the cn-accel nodes; this host is deliberately not in
  # the greater-China acceleration pool.
  lantian.v2ray.enable = true;

  systemd.network.networks.eth1 = {
    address = [ "23.94.65.218/30" ];
    gateway = [ "23.94.65.217" ];
    matchConfig.Name = "eth1";
  };

  networking.henet = {
    enable = true;
    remote = "209.51.161.14";
    addresses = [
      "2001:470:1f06:6fe::2/64"
      "2001:470:1f07:6fe::1/64"
      "2001:470:8c19::1/48"
    ];
    gateway = "2001:470:1f06:6fe::1";
    attachToInterface = "eth1";
  };

  lantian.firewall.wanARPSubnets = [ "23.94.65.216/30" ];

  lantian.adblockProxyV6 = {
    enable = true;
    ranges = [
      "2001:470:8c19:1::/64"
      "2001:470:8c19:2::/64"
      "2001:470:1f06:6fe:1::/80"
      "2001:470:1f07:6fe:1::/80"
    ];
    interface = "henet";
  };
}
