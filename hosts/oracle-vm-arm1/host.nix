{
  tags,
  geo,
  constants,
  ...
}:
{
  index = 17;
  system = "aarch64-linux";
  tags = with tags; [
    nix-builder
    server
  ];
  city = geo.cities."JP Tokyo";
  cpuThreads = 2;
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFQ90sIMx5qMxMzfYjfQTKT2gH1mw68ysHkXI30KWPIC root@oracle-vm-arm1";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAmhKsThJWWbTZavM6+Q9TrlLPVEVdxFGmClaUp910BsGYCjm6vjvWtXAipzNb1WQb6pqrw0mrtTCekoeTqv6YuPx+YDiBeFh0gQ+Rl/jcSCrF7qfOpCNcebBxgJpdYjm0ng9hx8qEtb0YFyYBYRgGE5WzeZjvDbZ+fQzik9mOd+2oMS5NTloAjC6GWxotinWjy7vhemkcFRYLn7jdvu2/SqF3vqlA8FkdKeDz8CFgS0WSx15Sz2wDd3oEefJXbcYy4Bo9xSBJdy/dm/kzbUeZN95evuixX2J+nx+HiLj6MSk11JRlcQZdLPKPXElf0CMtQu6WTZ6WqAiyM4u9rVIS8LYgHmFTlnqi9CmEWHPR5Dv5yZH9qo/Ed0CLTyPfUeSnNvIuTPwO/o+7QWlnULU6HPUJt6fXnTaXOo74jZ3LvEaJ4QczSIUOUGHl95mpXMeVyp2PuRQ/JkdTLm8DpYYrrXaioKPCvlY3s3pnp0gIhIU/GT1ykCK3yaREzBWhskomFubgkb/eJawVVz+YR/+taxbdEmIZIiE2gfiSDJRVx5AlFpAf4vUQQPPwGdOmoIM85upTMP4bdhZ0xvWpYlC1BA0VbdVHdjCiv7o5VedaM0Ai+UuvDqPKZxD32C5WHtp3EYv0V81IoRXx/ND3xtLIJoG1VwghsRHzEZv3TEZAG3rtlSh/didM35gw9kjUfJi7HeoZOSlHIzubzRHXalFYYrgLyNbOftDkwuTAh8AZHhCWWhH4uR4PgR57gfYDRVEovTUxDjaMV/hFwO+Z4tmWfm9L1opjhKIBEEltYieRDQMakK+KIjYOXgUOARd6tEYakOQzLpDgmC+MROrrDHmShtcSRFE01HYZuOFNkyJSoP3/dLhQTg1SAwTirvAi18Mf4EQ7BdKf+6DKWeTIEIYKvB1VD1nb/mN1jlyEcez2rRVAhWFeV66/mFvT1FK5aWMFWUIIb2xIQRP544fC5SmQnpbh/CNzsUHBuFeA4ieSB82qTkH0q65ptBbCd/PfaIa5E6/Pfvg1BBHFUBpfnFXpq0AEMWme0NXWLgD+obLgcNiaMpd5+voMcVvpL52s5ud+Ty+/leJLkNN//nAHMye3hOkM7uQohYN+MXDeND4xF8RxBLLFRngOqc+pS48bHSaypsww23V7+N2b/vBbqu9ZxNPr9OHp7ZTOJqJUio2Qrm+EvQGwC/tiTLMpgOCk+x7059L9+r10nN0cTf1XiKUX0JobnjQRH3b6aR64g6VoywZRRvvlSGewj42EHcJwieK4NvEomxFxe3LOaRFZWidZPYrDx4SaE80avrfPFloK2HRr4tXTgc4QInHxvPAYUbW5bMOiLxerknzS4AkhR1b97KSP7uyK/r+KqEiCw41a62DIcte/+Xr0uECqzMSJ8UqIdPyGVfxb5GKqj/6aLRI/SRq1tnw/obAxgVxM4/HmZW6PrhqqQLkkf2M05/OCzRr/FYrJqdHRHR6U3NwE1hSRwQod98ENp5pkQvWnSXdhwgUSkzJit/p6TN+Eubd43InavdBo+4lga3NH7guikkWN9gmzmeOm+zZQyPtaLB+ApL0EVXnYddFWEemIvjQ9SSypKWTiD5hFq4Eyc1PvwO7TIVbY/Eu8uhGNmJpUoJllUfbdDQHsyokP/9+TVRCzm30u7txlgFRIpJwJiXvTlyYfrYTccJ3vhrHPwkemoYffz9NdozMabyLwmhSAJ2MbGfb8h8Ub/mdn9PHdKpsIt5mmNw3Snx7ETq1lpFMk/pNXvADR4tMCqBwgZm6Gtpbn2wGi";
  zerotier = "f4b8368266";
  hostname = "161.33.174.213";
  public = {
    IPv4 = "161.33.174.213";
    IPv6 = "2603:c021:8000:aaaa:4::1";
  };
  interconnect = {
    name = "oci";
    IPv4 = "172.18.126.16";
  };
  dn42 = {
    IPv4 = "172.22.76.189";
    region = constants.dn42.region.Asia-E;
  };
}
