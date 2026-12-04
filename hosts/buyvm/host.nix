{
  tags,
  geo,
  constants,
  ...
}:
{
  index = 2;
  x86ArchLevel = 4;
  tags = with tags; [
    dn42
    low-ram
    server
  ];
  hostname = "107.189.12.254";
  city = geo.cities."CH Bern";
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBQbVssLNg4QyFNxPdho4VJ6eS+VGpbOfLUdf8ZTgYuQ root@buyvm";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVANykn3Y8spm+kw77QoiAPCUlIoZH9EWeouc8VJChhfqmCXWeO8MRksavd4CuQ8GoHAsTBiFRIhvURYx4mUtdg4rU0hBg+wXEA4qXHWGgl8G7Z6wvg7wnf6SPvR+cyAt66adNDg2kSq3EOI5iMQCxaQG177ST7fcINnjrnZ8VTxAgnkd9sSm9o4rqgW+lxIXmHmrd+juIKke5DsH3J6SVSuEB9nm4XZ5OAmKXAqZBEfSKE4dRqxYpYOckCsTgviX7bO/KyYk0sdGLDcP7n+tMoPIwbu4tntjqx+C+JpX7O42m6/hh0rf58o65PvftXN0uwPfXYQhodbl9+HBUZOhcrZBFcumOq7iQGziOLAP6ZVULIyeM+dAIevFQbv7RhHZujGXI10b0MeCfyb6C73pixRhjvtRCZ1js52WqYH++74fo991IQmy9vb68NfX72/airj1n+MgIar+TNHYOi6iTicQupQEdtp10mZmSePmvs58pKC3WCVxhIFZDiRBvb4eOrQ+1jW1VCfKvZER/STiO4OWooLHIMCHpxl/pX7U59RE7o3nqwZT0c+WMOQSNC6SF1GmHPiGZZX2SsNqmI/nvfe7HYL9sJiTIl6vQeKPhUVFr1mkZVCEDXeFadFKZr8B/jjzK8IL7vOzSIdVNczwKlNZx/kXhsnB5KqhCrkWbp2Ew3sxmGLZ4rKVwtl7iRbSf1zPauxVHtrUvU0d3v/qEe2phIQBSJdOE/5rhPVybvI0GHvdfX38FinMtul8uN8zBWTJbB7KCBtaosuGjeyo5jmTJRjH1jthmMrQ0DfaSxDzUdVekwMq0fC9rov8uNWFgx4Ir7itkXMnBo9bmAEjcIMT7uvoaqmO29QjO5WqnEgglr5bmjUUw+TyDCCjqktQXLypj9mx1k0J7g0DN4OtGjOYQ3DFgvxOanIgMfuhsL4lPgOAlFxdsD8tjcTroUizXzB5S+IC4K4RVWRnGQ674UUGW3GlaF4/F7daMhVv8QlLdODnRbFyPKvr2CS3uqXjAsh6hurAA0jU+d+xNV7j34rHnVvBCTgUU0C0dPea610lnRP0xYqHrUz6MoqKi4vHXnbjd+3zsdXqPDSWmiVLq8DQbBs3Yu7fspiBhENNYMBRsZneju6UKS9DXvzTK0vD8ZwkqIaBLKX8h8nJZWgFHCd3cya+cid5X0Vw9hOcdZUeYRMus10xZ9uAvvv6HSd6hxHnxg13boeNHMti4n8KkzrvicGOZYARs3/+aDkAjADat9Ha3u4TVMN76g2EfQWNjsM4Aa/eri24ueMVnG6LU83ooF2FZEXlscPpSuUatjAcqYVtVZ2T2E3P+5Sp9AFQiGJKLxgJATZwSOA2ZQKIn+0bNIZ8/nw7hJUf1Adt0gXx2W+7EQZFmSOOrV53lFE+YN0eRs1hqI95pngeXRMRbuxrOEHTqjJ3fcUNKDSMjG4htsOckPJOLC1vqVckq+7nCaB/0yvwMtbVAVAtEIS7QcnNoJXo+4T+u8c5d+iZEdpqHBfiTLYuhlO1m5O5BPhtkuliskH7bBF3tmS0JmjDDD4OyGmtYFITx4V1k7OZ4ML+zSk4PEa/qTfdEi18Qc2W6gahQngUCJy54rx2pQbjjdcZu5Ox+ik3OA18O+yWG8O3dkf1BCCejtpFIiWRmDkwApUflyk+iDOcraYIyvzS6B8JlCxWfB9o6NMcLOG/dkxEhEsn4/NEJo9D0TVryXfZ5LtdC0mwTSHBYnxmY+aFcSRbT1tVe5cjUEIRNG5GeqS39zIiatT+LbqRXunO+WUBKX";
  zerotier = "0cb952ba4b";
  public = {
    IPv4 = "107.189.12.254";
    IPv6 = "2605:6400:30:f22f::1";
    IPv6Alt = "2605:6400:cac6::1";
    IPv6Subnet = "2605:6400:cac6:ffff::";
  };
  dn42 = {
    IPv4 = "172.22.76.187";
    region = constants.dn42.region.Europe;
  };
}
