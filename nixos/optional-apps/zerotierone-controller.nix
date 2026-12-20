{ LT, lib, ... }:
let
  inherit (LT) defaultGatewayHost;
  ztRoutes = [
    { target = "198.18.0.0/24"; }
    { target = "fdbc:f9dc:67ad::/64"; }

    # Default routing to home router
    {
      target = "0.0.0.0/0";
      via = LT.hosts.lt-home-router.ltnet.IPv4;
    }
    {
      target = "::/0";
      via = LT.hosts.lt-home-router.ltnet.IPv6;
    }

    # SideStore
    {
      target = "10.7.0.1/32";
      via = defaultGatewayHost.ltnet.IPv4;
    }
  ]
  # Managed IP ranges
  ++ (builtins.map (r: {
    target = r;
    via = defaultGatewayHost.ltnet.IPv4;
  }) LT.defaultGatewayHostIPv4Routes)
  ++ (builtins.map (r: {
    target = r;
    via = defaultGatewayHost.ltnet.IPv6;
  }) LT.defaultGatewayHostIPv6Routes);
in
{
  # The ZeroTier controller is reachable from WAN by design (peers bootstrap
  # onto it), hence WAN local ports rather than LAN-only ones: TCP is the
  # controller HTTP API, UDP is the controller node's ZeroTier transport.
  lantian.firewall.zones = {
    WAN.ports."${LT.portStr.ZeroTier.Controller}".type = "local";
  };

  services.zerotierone.controller = {
    enable = true;
    port = 9994;
    networks = {
      "000001" = {
        name = "ltnet";
        mtu = 1400;
        multicastLimit = 256;
        routes = ztRoutes;
        members = LT.zerotier.hosts;
        relays = builtins.filter (v: v != null) (
          lib.mapAttrsToList (n: v: v.zerotier) (LT.hostsWithTag LT.tags.server)
        );
      };
    };
  };
}
