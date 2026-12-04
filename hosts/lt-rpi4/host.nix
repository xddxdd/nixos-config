{
  tags,
  geo,
  constants,
  ...
}:
{
  index = 106;
  system = "aarch64-linux";
  tags = with tags; [ ];
  city = geo.cities."US Bellevue";
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIC26HkVR4xcLafS7hhivVRiY8rBqHz9UtFmQYXdvnmuN";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAoT4uFUG+cw0/sC+gKRHDsAf1HYVstfrLgbKvDwjA5ozeX9iGoDpbQ1gyPoIUbbfvV0CEKwZDAjj7LGWJGoXI4HN86mXV/WvPepNLsAYjKm1raYHkKkeD4xcSbCASfzJw6rGtvPCu4AeiPSAjuOH0H00uuxVCEDw/EZE8YQisqLcryu6ylva5a2g3aPy2RUkEsQQLyuF71Ww78zTRbzsAyvnXzL25FpE8Q+YPhtDdnGhnGX+jPyNEMC8ttobMI8tgt9TpKjpfF7YVt1vyMD03UDoiE8calWc6fkOA6wBySBHUpdrPBiTg1Nt/ssqq26132kkVdfRbg7U+6AnO1yoma4AocnXNMDqif+Ld784STsjTye3R2PStPpyw77V124ZfEwXVB79If5qSeIjoYf0eANqwb07uUtnG6QYt2jFEFQIQAzAsGBshQ056lMTClozelgsENpA4orouvOYQlNdcLke9qhNTPDx2T945qAcWn0AMKby8CI4sU4ZFJ2Wwa5ao+EvVkZNlhidRsk9ry3QPsrSjAhybnEThe6OJ7rY+4/UefP1OLRhcYdn7n9ifEYQd3RwN8qaHRL46hqkgiMbuF4CycOtJYpEFEFSxWXsbfjHGzsV23UYXe6NRAvwEhJV/V1WSBpOrcShFnAqfXYOuLmHTf7CJ2X2HBAfCPfaE2FsL0xaCQH65rqgagwZDOo8W1JPMl8q6trVmdV7OUg6oOB+CAeDjsjtJ9yN3EpsT/MCUsEPqY0OGwhH6Y8im0mxU7wfD343RYpoqsgkaZpRgOdJIdBdfxU5cFP0JxVcDX9q/sTq0f/7maLQ3iUR1+QaCDXA4s8bJCI1dh0f/hzJl5Hhq4BndZwsrMaapUe07u6Hd6EP+X2w4G7R/KamPr6oSN5PhYVtVpsWWyp8mPgvO7hVhx2lzYfDVY3kUujPT5/13/AEsllKowTxa//tczqU8wOACmoBRmnMTZ4vJ5R0GppoVC8+tRk4A+g8P8ES6paEc3zF0gVc3KZwSi5wGPgXQ2833mwoky1WyT9/k5MM27hvvmW/tGFOhoGkHyf6l1D2FFWrB/BNpo4mDbCzP+3p3ic9Iq1ojBa/NnlInt6rScDs+3C/Bg/msnLJaAi5+eQWirvV/+HyAEXTTG5tcXWSKIeuyskzSxnrLLP8yhqFKX97vVX+GeZ5f42UGiOUz4gW7MyggXH1lHNuu+NwNQ0MPSpOpDGsjGQ6GBiJd/4dJbVLkNlVWhIYlFbtkXpod87cLIKt3NA0CxvlGfEZJlA7DMvMx+OXbKuEP7mJG1xeyXDspX0efZypwKi5JjTR5jBQCtRuNYtK32A+Dwfg7gx9kFlMxmHoZ4czuBo0S2/fkb9E68WZWUOZrNy0PsV8AqHvkCZjZGe+Go0zLeJEg7PnWcXSFyVmVi8BIXfLISOwemvZ5Lr8nBeSZIBij7xrc3Ydpv0a3Jnn3OHhpd1qB0e8RVFCzxRtGQnvBnzsbFc/QJt+QMGLQ0vtczVOrXRdJE0EMerIeVtH5XyXJCAKqRORSgVlJXf07+nzIAB1C4sDXdkmN06IeKIKe9oJG3VvKKBYRgp13YzMtv5BgGrXpo1XoPRk7mu7hRT0AB1WoZAu3xZAz3F+M01I09osUJyCcVJtzu3fNxr38lEAlRRaZ6mUlHPZgVG95SjJw+M+2YDUScSqv3s9bI3D8PXCKEkAi4Hq0DXqA1eequJpUKDa+hlKl7CDj86ml+xcoAp6t1phodiCscuHB+oFRvN4Wx0Cn63k6DQVwsgRt7EtUSZoSYtLZ";
  zerotier = "d30cb25554";
  firewalled = true;
  interconnect = {
    name = "home-lan";
    IPv4 = "192.168.0.6";
    IPv6 = "2001:470:e997::6";
    internalIPv6Ranges = [ "2001:470:e997::/48" ];
  };
  dn42 = {
    IPv4 = "172.22.76.125";
    region = constants.dn42.region.North-America-E;
  };
}
