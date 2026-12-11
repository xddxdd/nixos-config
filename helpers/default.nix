{
  config ? { },
  pkgs ? { },
  lib ? pkgs.lib,
  inputs,
  self ? null,
  hostsBase ? ../hosts,
  ...
}:
let
  call =
    path:
    builtins.removeAttrs (lib.callPackageWith (pkgs // helpers) path { }) [
      "override"
      "overrideDerivation"
    ];
  helpers = rec {
    inherit
      config
      pkgs
      lib
      inputs
      self
      hostsBase
      ;
    inherit (inputs.nix-math.lib) math;

    constants = call ./constants.nix;
    inherit (constants)
      port
      portStr
      portForwardOffset
      firewallPriorities
      tags
      interfacePrefixes
      defaultGatewayHostName
      defaultGatewayHostIPv4Routes
      defaultGatewayHostIPv6Routes
      zones
      reserved
      reservedFull
      stateVersion
      asteriskMusics
      bindfsMountOptions
      bindfsMountOptions'
      dn42
      neonetwork
      matrixWellKnown
      nix
      replacedHosts
      ;
    geo = call ./geo.nix;

    sources = call _sources/generated.nix;

    inherit (self) nixosConfigurations;

    hosts = call ./fn/hosts.nix;
    this = hosts."${config.networking.hostName}";
    forwardPort = lib.mapAttrsRecursive (
      _: offset: this.wg-lantian.forwardStart + offset
    ) portForwardOffset;
    forwardPortStr = lib.mapAttrsRecursive (_: p: builtins.toString p) forwardPort;
    otherHosts = builtins.removeAttrs hosts [ config.networking.hostName ];
    defaultGatewayHost = hosts."${defaultGatewayHostName}";

    hostsWithTag = tag: lib.filterAttrs (n: v: v.hasTag tag) hosts;
    hostsWithoutTag = tag: lib.filterAttrs (n: v: !(v.hasTag tag)) hosts;
    otherHostsWithTag = tag: builtins.removeAttrs (hostsWithTag tag) [ config.networking.hostName ];
    otherHostsWithoutTag =
      tag: builtins.removeAttrs (hostsWithoutTag tag) [ config.networking.hostName ];

    patchedNixpkgs = self.packages."${this.system}".pkgs-patched;

    cloudLanNetworking = call ./fn/cloud-lan-networking.nix;
    gui = call ./fn/gui.nix;
    inherit (call ./fn/interconnect.nix)
      interconnectIPv4For
      publicIPv4For
      interconnectIPv6For
      publicIPv6For
      ;
    ls = call ./fn/ls.nix;
    nginx = call ./fn/nginx.nix;
    sanitizeName = call ./fn/sanitize-name.nix;
    secret = call ./fn/secret.nix;
    inherit (call ./fn/systemd.nix) escapeMountPath;
    tagsForHost = call ./fn/tags-for-host.nix;
    translit = call ./fn/translit.nix;
    wrapNetns = call ./fn/wrap-netns.nix;
    zerotier = call ./fn/zerotier.nix;
    inherit (call ./fn/random.nix) random randomSelect;
  };
in
helpers
