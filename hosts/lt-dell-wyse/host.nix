{
  tags,
  geo,
  constants,
  ...
}:
{
  index = 104;
  x86ArchLevel = 2;
  tags = with tags; [
    client
    low-gpu
  ];
  cpuThreads = 4;
  city = geo.cities."US Bellevue";
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIC+nkuHwpntl59FxnDY//bUUjDZgxFiV90TdIa9zcl5M root@lt-dell-wyse";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAEYLf7Lbq3zrAlsSqBfWLDa8auniPJ1Er5kQ9nmzQaWdVnzyS4lgVt06kilYRq1JHHX5es7hZCmZME1reP+GQq3durApZ02yB3ysIb3ETBOj9WQHlRNL3swnXSrn8RYUWJpdJDZ82kMkdFJK4MHLdd6qPx7dZuIN5J6tOv4xw2rzRjr4Onxcjo0mN8shf4IzGeXGoY7bfdfbm2LjB9K8Wkw6PENu1kBjlsMSwWTYXEm6pY0iAXdLK4ZRpXTV2drL6y4ZIykWnG2oaWn0P4k6N3W3K+U5EA0+pts4iD3piAD7oGVq2LzTaZ+3mFtNCtYBA1R5PliMitV7/4cfxHSfzam2aY3ErPYGpXMeuYsv9CzPpyTYU1jGluXtAGBt85DimXCpdyBxQzd0dOrNjt3C+7tFq+9sr17/cRz8ZlcOlK7b+wfSB3dr9/MlC0BQAOqWKkyKkHGRhS8bJErh66c45zr/MeydHNzBc2yj1fbK1OV+Jt1davegiqMt8esNfqCL9b+V0D7wnAKFol4GlgLRwOldhyxOH6bBhoqkK5/tOh2HgK9l4BHamPt62jf1e4LJELY3PyYi/6vuRITm4ju2v6nHqHDF24yC7JtZACz23EtI/8lcjYJ/LlO+TmLvs6Hu9bq3wpbtSzSNJCdpeD+vadK9ex7bih+m/DZWXok3P4otEi2knI5H4ZlIFx2WALVuX9AWCadMiTK5vvsXRniB335VqZlMrk3feDp45v5jiQUTuUZQ+RfLc9+gfQQcTD7iMHOa5B9T2antE63p7OuOgfIFgXtUeqayL0/eKf9oszgEUSpkzmXX1Zw9Gepr+FsmNuxSgtzADEziYDszh6QFl5VJwQG19wh3l+hDuVoFMKV8VqQ0F0wZjnTY7HjdP/E9nf45qIkYl4O+QNYSgyRnxD8GIRM9F8Kue0QRa+rQeaBjwBbjb/3i42OjkCbZfO76yOUN76trkYhEBiMk6znDvEMwIHmJ21cyk66krn4dvOAZeO0gynqFFRbjUXk+cBUArptXa2eoBFTH2C/pzFmsgfsyH8nFsOOtgqHmILBAibDQzHolZAOzIHpu8Ii+KSkVuNfS/xnNFHTv1oQqoPf6dNKLv5TQNmnV5UfVKmh+Pso+SWZdbLBXe/u0AkDX7mdrseP0VBZRpnSlRheuU5QhviQ1irgIxI4VTyxjMc5KI/6uocM3EEV//z3yGZmcslr+FWQYFgU46r2LxQmW0hP/wNedKVA963u1YqxLNJvCEjDK0xT6coo9cHpbj+x73KHNqQ73V6nOC3P1lnCPjPHk3c4xmFhjHs7Fq3OW4OuO9bi0I6rlqQSZyJAyGt7tZ6hdP+binEoBSHGnfPVdD7XwXD8lELd5TenphR332LC8gqCHqYoZtHKVHDCtogFyG3rzglIzhp4MlSl+8YPh/HzxFZS0JhLtv2YYz7MFxw3pEY7fKlc2lZWJl6nN3SnPH9ZUPIB7ajA9g5+Y1JOxV0H5JfbeHnsSQCUO70cimX0/hfNozeG8rbdcWnq+e20hb6jmP/pYDt4pvWr5S8PLSfW1tFZD0aDy/AJc+lKx8oEoF0raiFkeLCo2V7Sw4yueOe7BM6hJOZ7ps2x8cm9/Sssf6Y/QfLcL6D6kbvhBCqvEML9MMXf1SEwb/OWSybEtttkuXNQ66LZJDYdWc1z9feAw7DG19oCpd1I1i8QIBLQAPRpKsS8ZckroD13JalUMmEdA/4t6jCe3v51rr+LQWBBDuQfWfrk6C26sHtEwOV93rkhhzZEG2t6QyvP5p3jrT85xS";
  zerotier = "91a183015a";
  firewalled = true;
  hostname = "192.168.0.207";
  interconnect = {
    name = "home-lan";
    IPv4 = "192.168.0.207";
    internalIPv6Ranges = [ "2001:470:e997::/48" ];
  };
  dn42 = {
    IPv4 = "172.22.76.118";
    region = constants.dn42.region.North-America-E;
  };
}
