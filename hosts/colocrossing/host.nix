{
  tags,
  geo,
  constants,
  ...
}:
{
  index = 8;
  x86ArchLevel = 2;
  tags = with tags; [
    dn42
    public-facing
    server
  ];
  cpuThreads = 8;
  hostname = "23.94.65.218";
  city = geo.cities."US New York City";
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJ1UoThuUBGlXtwI8shM2+ge/9VWBzwUE7kDvW2BvHgK root@colocrossing";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAn9ptqWb/Cy5AUT85cLIxXma9Y652iDr97Jk5CmOBTV2wt+yi1sdbWntOehtucfvsYH9SmdhlJZUg5ur4DQLz1vdbqCmrzbM8tJhw1MvyXVaTfwKkpFuZk5SqGv303fwH99nBHm84Rb6BzRtZOOxXFADkZXhpLmareATfCSW6XRydFUZNb1Bd4OlZ6aHnQwLy8yZOy5OrT5Je3rWWw7VSREwyrJONDJieFB0AiwFcwiCPejj04Q9kdSLvHeBNgoCumymZN0rEZW2coDMR2u6uLaoG5QMYw1MEgohg7NbfSC7lkFverYiwSwuO3zL8pGQYNiyH6xKKcfAUXU+Ib5nGo8XcDkDdN5c3mlejTK4BlmjjclCjFN8IDZI5OXKa6v+UoJRl/XJxkj3x8DXM7Fa8C1P4/bur4L+7ifcCUePMXLQAJXC9i/DzuXZXMNdezJmh6XShaRcNfTpcQLU/cx+LJSsb+5YmujnNoRRteFUVBpIb4rX29neDeyqJErCJgw2ouq0LklxV/0DSSmwyQBdqnANaaM4zQItIT0LrX8M+EBcDsDeqwPLLxMhYMSIm+tgQe1GWk5Be7EIlhH+CGWbJlBzKU8+02+0tvpceVtoRXhIR7LfOZkgBHp6E0AEXkqq4Kfz7Bqpo+Zg4r/5xWiHiF/L9czBlhAZmDde+JHXR0MqyDjMTedQwCvTke2lqFgVsVcFZKt28opTskeq6UyH03jhbxlINCp+UatW2sAL5MVVMAhy/OKPcE8MuzGF+INfc13IrXTy1VIcF1+3ou4teKGh/CY37W6G1Mo0/+PmB8hAUgoJAMhSoxL7d3HsHpl6p2xBRvVVXEl2WP8KKJUN50sC+yzxzxXrcUcNL9WE7Nx+50xh04fw2QRJRQMLeTIbexj5dUfCGS1pTQNU2d7eSAX/oez93KYxN+rmWHRW5ztA9uRtPEKuCwhRfokEVHN0mxB/O1BG8y+7dvjVSLsQ75EmPJmtcnsz6J/RGN/LOwaypT+jyjfMO4zErdsW6QQVEdSCEtvsNRGwRy8VOVNyyVVh4V9D+ABWbVU6fFZHz+KAvZ4ajYw7BwWNws6mYHHF4vOAkGJLmkqNRMf3tJPHZhfVLkCGHi5VN4ePBXahb4kHxiGJ3MwAI8qzhRR0ZQVTjV/zLzn2qb2H8F6RQdgxXAdhyOqKQZ4llOlXEKOKLCfzeadAnN7D49tf8iK30ODqk7mkIkORN3GtknxVrY4wKjDZMgiMKX26OO5rvMNIq2X+GU/6HV+BFxGUH1EzufKaY9kZunCKcE00jSwZYDq+V+7w5Wxb2ttzaeNKjqs6S7x3l0g3v3hmNDa/HgQppPYyEUbngIEdxxhAmOE8SrygMFDR0s8etalx4M2BDxaU57Q+zuTa8B2+9axD8Sx0eIzL1OnTVVjPukaNh0Ic7Ok/CRbB77BXbcPaEWY7KhzitN3YAbjzH7xuWpnG0fGstgY7aNlOg0cnpt8MqD0taHKgwO1EVCJwvrBxVzIE651Oo2OYgY5DZB8hOuNPN4oR+35yUP+glmUWjPrTPI4pTxc+8AsRJkXpkRtHiUcCBpfCWxYt0eHMhBfX4NdussgF1XBIuQbpOnUhvUrE2b5xO+Zw0+BlznVyi1fi/xwOF+b+pubXaNZvhdW29Pb4OJsOEsk95Cbe2k2vWpBejbD/7QDLaSH1QlJEBaDzGlBizh8sCKOa0JqaGmpvwq3bHBISekV7ibyrGDLOPhzrUWvA3SIltjUerm4CYVfsp3ccWD9PIIQ2k+jU7cJZTIQLDQ/drr4qp";
  zerotier = "956b40425d";
  public = {
    IPv4 = "23.94.65.218";
    IPv6 = "2001:470:1f07:6fe::1";
    IPv6Alt = "2001:470:8c19::1";
    IPv6Subnet = "2001:470:8c19:ffff::";
  };
  dn42 = {
    IPv4 = "172.22.76.190";
    region = constants.dn42.region.North-America-E;
  };
}
