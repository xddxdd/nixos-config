{
  config,
  lib,
  LT,
  ...
}@args:
let
  inherit (import ./common.nix args) community DN42_AS NETNS_AS;

  channel = family: bits: addresses: ''
    ${family} {
      ${
        if addresses == [ ] then
          "import none;"
        else
          ''
            import filter {
              if net !~ [ ${lib.concatMapStringsSep ", " (ip: "${ip}/${bits}") addresses} ] then reject;
              # Namespace ASN is transport-only, not part of the advertised path.
              bgp_path.delete(${NETNS_AS});
              bgp_community.add(${community.NO_EXPORT});
              accept;
            };
          ''
      }
    };
  '';
in
{
  bgp = ''
    template bgp ltdocker {
      local ${LT.this.ltnet.IPv4} as ${DN42_AS};
      direct;
      passive on;
      require as4 on;
      hold time 9;
      keepalive time 3;
      # TCP closure must withdraw routes, never preserve stale announcements.
      graceful restart off;
      long lived graceful restart off;
      ipv4 {
        gateway direct;
        import none;
        export none;
      };
      ipv6 {
        gateway direct;
        next hop prefer local;
        import none;
        export none;
      };
    };
  ''
  + lib.concatStringsSep "\n" (
    lib.mapAttrsToList (name: value: ''
      protocol bgp ltdocker_${lib.toLower (LT.sanitizeName name)} from ltdocker {
        neighbor ${value.ipv4} as ${NETNS_AS};
        interface "ns-${builtins.substring 0 12 name}";
        ${channel "ipv4" "32" value.announcedIPv4}
        ${channel "ipv6" "128" value.announcedIPv6}
      }
    '') (lib.filterAttrs (_: value: value.enable && value.enableAnnounce) config.lantian.netns)
  );
}
