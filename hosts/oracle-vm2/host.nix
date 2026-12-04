{
  tags,
  geo,
  constants,
  ...
}:
{
  index = 7;
  x86ArchLevel = 3;
  tags = with tags; [
    public-facing
    server
  ];
  city = geo.cities."JP Tokyo";
  cpuThreads = 2;
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIP55X/sjMFfiHpXsbqr5J7L/ggm8OqHwsXXvla6o/f/e root@oracle-vm2";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAFNY4aE9JOZyuBLxFOd6drvTZEvUSV8/Snyd212z7DDYGvSBy8Hs3+wV4bKeV9oGX1+TebP1nigE1W2+UKrKi/ok64QrSZj9Px2cJvFQuqbCP/c/I3qKKWPAaQtgttTVHXt0/WZLJTXa/FfCO+6V6YL9aocSzp+vHmmQ2qqB0Bgmg/u+gt1jZ8ToZQ6Cew1GyJCzBvcEjnGPMEuXSc/+BsguIQGeifugZppWJx+TrClHont6R0zKZrgFqawlbbyrqPP398b8TFxAF4WZthJGyTqzrdyQnnS8UmZguOKRQnWH58xDX3DAojqURhq+xhc4ZFU6NtKQBjBmZbLEC44wh4zvqhydUR1BonVV4LzYTXE7k6Nv8n0OxkNnRL3YzlsBuEQsG9w4BsiHm2x3/dL26C8vPKUJywr1UQaGbx8TX5M3Kdi4DCgRzC8/ZkchINB9WpkC2jXY8G/lV2Cv/g4u0YjMjjQdeFP8UXYzuqJvaUmf1d4VCsxcip7BRN2lEXOQb+nhgwjSX8aLi3XZ5uU7edTE7mG+dNLkZEexdQX4F+RRwSY6gHF0PP5Zl3qheD0AWmLM65UKx9CuLmwz+7bLaYRC3L8ZzRanZfsBOCPr1GlnMHjdPeDJu6+hg/p4hp+/91cfoKi9dGGQF7FSAx2l77+uPbiZD7Cdmu44McZdakWvAqrHW0A65htoXhpEYq3+8qDtL2NbAAttGeHkYsUJ6zrkZq5kquMEBWpww7RHG8yGzpWrlbGcm5ARlc4xVgYpW7bQvGWUMsK1jqI27tVPJA48JGZ20VDOPdEWyAUscBT30lOcDS3UEl65q02wJxwznhM7Ql254eAFytFDbjj8F0yoEYFVIVK9uiE4i+uTb6w+I150dv6/4TpdqDptSl4CUfh79dxQUOVXt1EURSwdKUt+fhVd7PvNMbScsXqsKQPjBeE0SMX3sXg0qCv8FpPWt9x9PL5eLFOqJLiCsEjLcM3OIw40NIHakdhwohsDRSygQ86YA7IIiK7+ENKLiYRl/vIeksssfEA/qvjpQtHXS2TomwvtZnL6Eq87XOxhmGP6aDNv/Q+WJbJEddxgroEBV0ihNQl6EwtiOiEPnbcxEyGY5eAAVAWYfVYuBCX3eTjbpLqxTbHM97x6+sRmSBw/617P/9MRcmfbscecDuMIRkB1kS+W8yAWfE90ZRaiujJclH5ebKwXXB22r4VFOAQDCjqxWI4leJVXXOXOXJg7zuJ78jHALsHMjydq+9ZwGL5ioxhUGUSvgImH2ZMyh2AhxCGSAoPDgI/Yc8eqydjyhUWnuRnA6m4JytBUuBZipdp9pfYH4+Gvpw6KHaL8sea+R02NTD94KuMy1fSNYtmh64qTCyQhhC+Q0zTKitSoZnfx6jmRlsp0N9IcyEDWqU8QWDIHzIe2v0KhHJBeANWeWc7JbAsxL2PwxlvONGnA+zsLCslOxEGfUGoSVVNVnaCPaJtnaUGhmQB28pS4ZY5JvebdB/ZNajWbHWM3z1MC5J9vAe4mznAas2VwwUNXJAI67fEC7djVyVM4D/XZfd6YVMEbZexI6m02zaoqlC95zP4fE/p93rz93/5anbL0mWxGvqtCTDio0UidbJDQuJxsQB5pawbrDv/eQVIQIIwRBouzoHTFYgjsNzIOTeVRyvFPP9EulI/1Oyt/+6jd4926yZTZcvgkSTcJbz9HF9TgVUTwkPy+aImlVj9k6A1KBmz0S6SPtdu7Eci0bipw3hwzWqMJGiq1kjY906RuSFFlILrVOBws60umoCUJsZt7b/Ttp";
  zerotier = "bfa7ce99d1";
  public = {
    IPv4 = "140.238.54.105";
    IPv6 = "2603:c021:8000:aaaa:3::1";
  };
  interconnect = {
    name = "oci";
    IPv4 = "172.18.126.3";
  };
  dn42 = {
    IPv4 = "172.22.76.124";
    region = constants.dn42.region.Asia-E;
  };
}
