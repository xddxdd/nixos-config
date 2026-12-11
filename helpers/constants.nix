{
  pkgs ? { },
  lib ? pkgs.lib,
  inputs,
  ...
}:
let
  call =
    path:
    lib.callPackageWith (
      pkgs
      // {
        inherit lib inputs;
      }
      // result
    ) path { };

  asteriskMusics = call ./constants/asterisk-musics.nix;
  bindfsOptions = call ./constants/bindfs-options.nix;
  bgp = call ./constants/bgp.nix;
  networks = call ./constants/networks.nix;
  ports = call ./constants/ports.nix;
  replacedHostsAttrs = call ./constants/replaced-hosts.nix;
  firewall = call ./constants/firewall-priorities.nix;
  matrixWellKnown = call ./constants/matrix-well-known.nix;
  nix = call ./constants/nix.nix;
  misc = call ./constants/misc.nix;
  interfacePrefixesAttrs = call ./constants/interface-prefixes.nix;
  zonesAttrs = call ./constants/zones.nix;
  publicSites = call ./constants/public-sites.nix;

  result = {
    inherit asteriskMusics bgp;
    inherit (bindfsOptions) bindfsMountOptions bindfsMountOptions';
    inherit (networks)
      china-mainland
      dn42
      neonetwork
      localHost
      ltnet
      reserved
      reservedFull
      ;
    inherit matrixWellKnown;
    inherit nix;
    inherit (ports) port portStr portForwardOffset;
    inherit (firewall) firewallPriorities;
    inherit (misc)
      defaultGatewayHostName
      defaultGatewayHostIPv4Routes
      defaultGatewayHostIPv6Routes
      forceX11WrapperArgs
      stateVersion
      tags
      ;
    inherit (interfacePrefixesAttrs) interfacePrefixes;
    inherit (zonesAttrs) zones;
    inherit publicSites;
    inherit (replacedHostsAttrs) replacedHosts;
  };
in
result
