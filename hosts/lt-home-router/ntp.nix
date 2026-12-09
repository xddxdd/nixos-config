{ LT, ... }:
{
  # ntpd-rs only serves clients once a [[server]] section exists, and then it
  # answers every client that can reach it; the rules below are what limit it
  # to the LAN VLANs.
  services.ntpd-rs.settings.server = [
    { listen = "0.0.0.0:${LT.portStr.NTP}"; }
    { listen = "[::]:${LT.portStr.NTP}"; }
  ];

  lantian.firewall.chains.FILTER_INPUT.rules = [
    {
      priority = LT.firewallPriorities.early;
      text = ''iifname "eth0*" udp dport ${LT.portStr.NTP} accept'';
    }
    {
      # The HENET zone accepts all input by policy, so NTP is closed explicitly
      # everywhere outside the LAN interfaces instead of relying on the
      # default reject of the remaining zones.
      priority = LT.firewallPriorities.preService;
      text = "udp dport ${LT.portStr.NTP} drop";
    }
  ];
}
