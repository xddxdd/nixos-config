{
  tags,
  geo,
  constants,
  ...
}:
{
  index = 9;
  x86ArchLevel = 3;
  tags = with tags; [
    cn-accel
    ipv4-only
    public-facing
    server
  ];
  hostname = "38.175.199.35";
  city = geo.cities."CN Hong Kong";
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICBHe0spTTxgOi7RPU5LGybbh7a76vqWTlVnK69LYows root@zgocloud";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAP/BTEYW00r33PJ02lcTfTPnUzZ5Z86juXJ11JT9KEQWa6tSRiYR9L14silVKfNzBUfkk38E9Xx1h8FbpsGZz0xm4/K4ReVAerZNTdLREquoLiLODIa03xeGm9zqEWv3h9pdSKLTNKpfJ0pz+9X85yxXgsZgLHnkzUDLvbGwGM3/HJzpmD93F1ShrfIpKH4zBPTfzFZZTEBjeoJu3jGw2w19cvEoQ7glW8DAr8y16sLTJo2TqAXMSQNvk0fSDI/9H8MIZZorSFcybKicgNUVCEJZGGTssqBkaEnK7vL/kOkel/78cotJl9+rmR8kZUgfdy15PUSMNs0MoB+u1I6oultiOXDFOLwKUkYpqDfpzTaNcWFJY2JigifQeNDn8CIRjmvD1liH0LN/qtF1fKmAcYYOO3SMTyBirYHvwaAK2lV9r5wghkat4sQDewwH5Ab23KC2KKC0zC2UcgKtdYERQX0vLdlHiCyohGCW+lhQ6sqkEAdKqMqDYmGcBSMPZaJ12gdYEz7+G4lLPTSFhXMSHwEnuLoW+OzsULgWtwd7oj8AZbWi2BmwVbtQ9AUOJ5qbQ3xSJW3sVH7pflc7MoFCBNlFvjlBvedyMdh3LRh9xICtRnIjWomPDhqkBliGW2K7arMi3nUHJ7mcmpiCbMkwmbB+gKfds56Yf62girji4Bqvhg+1noZLb43xhzxJerdf7mdMDY2aTXU1dSSu8+1ZOdeZjPLqsx8NCliAdvbTpak5Xk8wJhVqYxJLXRtr+BGXdogkrBZU2PAMG2H1uVSrzcTZ2T9uAFG9tYYs12QHFkuwSP5NCu9BplML1yD9l77FaP0bqkvZbVe431zo9/e+IYjGEPjlSswZRT++r+H+eGHHMx6031Tq8meaTq33JZyKEoPPPXKS/bDGpAFzICaEpiN026SeV1RqW6VxQT03H9jB0e2b7eXfFKOzjNs+a4rQ/h/SzGwtvxT7jMfkvNpy1p87ID5UKRiYXclSbGR8jnhyusx0NDr72l67H0rQuxyoyDUU1CfXZTrZFdVcA4g/OD0exUmRp/JLKcTFBUlQxnRKLeR02f9RhCHiGfogmG75mUM9C9k7aytRlCctlkLbS/LB9GeYAVG1pKTyf+WaIs6iqGY5Ga32yZgVslDdKnFf6V0L16g20RlNpjYHNVLUUKGb3GKeaYr7AfBu4+GmdoOIUYM7upvVsK2Eq1tTAvLNgdSxCaxY7rMEaUUMFZb+S+UACf+G+MhVRHMBoQEZjqUzzaS8rAfPs7wFX8mzdkMH5Y06ySsxVOiummBVwBUHk5d3XZggan44tZ1boRgJGLotFp5/gqjsYsqDXu0Az/EhBhCJjfIhMY8G9IfcxYzthnEiP1YjCi/A8+MCLDXDJ5WX9HyirDpnpQPQwtQ7aSO8jA5Lfl8Nuelr2rFHy+y/+vlljiv+q7XjwqGIIE5xeiGV6t2bzMj4kk9IWRYDjl5MW19IXxT7uykPAmtu43WEe/EhshB+dpN28VcUxvvLCKgv0IF5OvIDXNJCL853ZvlnpL9rkrzaZHorTYtnHvm1pkw/q3T3sCDMM2eCSxGBlekayQzw8TiPYX8tSeOmLBZDXq5HRsjGSnk7vgYBV3Txu8DtIh+uh/7LP9gEC5++R+zzYgwcB8umNmaPNQKyf7dGu41GXf/SMf/FrlEJRtFU2VyYhOroyEjfHyMIqofTcHeY13PC0tLpIFgIsUF12v0MtBiTLKA6uf1WBtv+yLuAuDQ95t1fCJi52bli27KyTB8pT80ls/XbiLDinNtkSi4/f";
  zerotier = "57a134d631";
  public = {
    IPv4 = "38.175.199.35";
  };
  dn42 = {
    IPv4 = "172.22.76.188";
    region = constants.dn42.region.Asia-E;
  };
}
