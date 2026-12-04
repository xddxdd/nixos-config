{
  tags,
  geo,
  constants,
  ...
}:
{
  index = 108;
  x86ArchLevel = 3;
  tags = with tags; [
    nix-builder
    server
  ];
  city = geo.cities."US Bellevue";
  cpuThreads = 128;
  vramGB = 24;
  hostname = "192.168.0.2";
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFVku0tEhzgfN+ZjGT5cN8pqx7Fy4PizhK1nrmwwZhDH";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAX276HqvRfXzz+Hzvjavw0j3vBJ62K8hhWPOBGgRMSzWUu/LcdiO0izCNgWL0iebRjQCjr+ExRpzRvvSJkQeO2/SttVR30jneJfsu0V7w5faj5XscmqffyemaRRQRi1xLBwJUzrrrzdqnJH0CCP4RbbKq1ozshfre1eHhWw/7dcUk3TALuXD7Key7BlKvF2RVhwuzqxXSZkoT5YI3BQe78LnBFlo6Gr1sYpmD6522wJ76hBpsHtfkLKxUg295mIU7zKrV8rMphakKfc08P6e8j1WO58M5yaPzLpwxF0WDIZaDYVklgpB+EdRoE0KYAgU+FidlTxxDn3CZFZS/NGZ2cVTrVKjlJy2RY+F5dfsxZXoniWpYRfILj8QbpojXwQDmVbYuIKZ0klnDeeok0I55nWj88WHebq38bW4gUMcBr+YxpUHeVhrEKmfTXvqja0KwmH2eFRQDzxk56BqZAMLqP5QU9O0tyfEO3jxldBLSIRYLu6KFjoZ6m/ySTwp0SW9vgpGJ/A5ElkMXEcpIbx8HHv3PWejryH+AKwoLLEi0eJWVt2+3of/KgoZOAZnffyrIUO/CemcYSgKO/NgNQZc7TZf+oaiqfR0+hsDoKmCfKJzKgtYJYEftmcQ6N89F6Ptx9jmb6P/zkBPiPvOvMi3OKdKQcy1HNNSB2xVuZws9pslzfLnrqn4J4IztJtk/TYTgYzVdjiMevUEEIFQnO34NCTi5KAOky+LjwEO8YS5cq//f920vP+BAC6Y49YMvQ1NrrbvOY2QxjcYzXyN9+lP7Va84ZPXhSyyJ94BTgIo1ZnBYCPewSp2We3IpCyKaTySMQUGmbJl16SUc7oC5Pmu4gfU2HbEE3WxtNgKKh+6dI1iQev2PAm3yM97sPviANE0ux/XRw7s0Vz+CKtSoWGaUG1KZW/+6XQOH44e0GM4mY0PSN4LsPivEpauHnWetQsrtd5CLnOVtz+QQ95+SMDeTD/5zMOE4grZ4k0fPjO3CJonohCRftaa+ocrDKlta05UO9pP5+7sS0ASg5skra/rN2vOtbyHwHiG167fdJ8Z1Yz968wERhLGCoSofu3e4FHt583I3WHWQpg9Q9XQQ4RXl4RXaBbNHE+dsjM6cbSFnXx4W/W5CMFys7qY7z3XLe9Z9sOaztbY0ANVMNB9H0YzNgjQZG8MF3nE2TEu062f8by5KNhmNxoqn7XiqIOXpRzKxkuPHejY5IzwtrIM2sbr+oS/3BGk6eMZafQbbyZI500T3rW3t6M7JUUlApiAYGBNKFpjH51WzRZGTO+O0PcCBhddUCbU9TsVgAAxrdazE4Tu8UBrKgQoo1FVn8Jv7Kunn3VR7ExAJgNBFDv3MpP4ZGeQdTEh20gjWFjJH321IAFHvTYTDsDd0Pf3InEqYGRbSpMmDRkfh3cx9yWqw6IbXgrpzwKmI4GIL2K7MYYf5Xjb+yq3KLjnySZMrMVon+W+oUXQ33b0LSfTEj4kb/Z6u48WBZvhbJ5i6+QDo8HzEInDHFV4wLdnqdV5IWeGtwU6rWFeX2pkMtDZR4WIx4kRbogERmutGDpznBtgtUYkJoHPt5tpLlHEbqDokCFzVmhaMbzHNE5I344yAmMiInjkDb8Zx8gPP7zdt9WYcbadECgK4XbE7VpjJXVeVf+ji2HaEdOA+pFJNH9BYDaT1YRUD2/R4ZvzMqckrRdJ3rLEhb7kMeOY1zPNQoKBCk9Rk3PUCtlYyas+nJY9FNZiZDaxAo2VQFZKKLXw1mRcXI7H+S7UqsshOJjoiEfs1LVN+mJYi";
  zerotier = "afc60015e5";
  firewalled = true;
  public = {
    IPv6 = "2001:470:e997::2";
  };
  interconnect = {
    name = "home-lan";
    IPv4 = "192.168.0.2";
    IPv6 = "2001:470:e997::2";
    internalIPv6Ranges = [ "2001:470:e997::/48" ];
  };
  dn42 = {
    IPv4 = "172.22.76.113";
    region = constants.dn42.region.North-America-E;
  };
}
