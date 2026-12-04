{
  tags,
  geo,
  constants,
  ...
}:
{
  index = 11;
  x86ArchLevel = 3;
  tags = with tags; [
    public-facing
    server
  ];
  city = geo.cities."NO Sandefjord";
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM/cnITTzfVRdAbforhVZUXemDZ4DCLNOVVOdP6tCECn root@terrahost";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAHZuhrKtAuwIoDx/Mx/QXI9gaASiVQ/05aFImhfUCW+kSzzRDUA4JvaNL9+p9YehY2/+6lvtOc5mw1QjG3sJUZdRMVWAVQD7t9NsWBu5ZRpvII07digZVEI00D/RMQJk1nwr35vtNa2miRhckWA+VE3c/KhdJ/RG6x0ADg/jfkmdk+zsGMteUd845AyIEZoVAl+BfN+1Mbwn3xf4DkMN4z6h7/5WTiR7CatFZ7k3mDKJ5wBqX4KKo9yzbhQ4DXwEbD8Fq7y1MU4W/s8ZJswJ93pxFf9sFR7eGLMLJqKCjD8y145FXowwQ1PECuBPWXfaIJUuLj7KCf2xTy19vbk9qK9Zjt+KqHtQoFW+SDnMVPf865qdWHmAjQflE89WUkCD3V7uA93judZN8Xf9b1mSR85qcxe+0dnNPflyU0d8ZnqnYFic6VcdgO18Z7WT623Pu2pnH2WugxVJZNX01+olfmSBYgUpabq/NeUw5EISq1PxkARPE9eEg8O6Hqw39XOEBPqLJPiGCnxx/Rc22F95CKUuW6Rmo8Z/MLeM/bIS4gxmwycgp2X7sWKzrRzXW2FBSjZLAZheW9XV+r1o81ZH6jrG7ZN8+WeSqbBUetn1cK9qkCadYeN+bY1BcPyrSOewn/zQlOr/RQogLvlgDpc6GBoZBeQigXj9i0CRKTYZ4g3ImnT5DmwRs7ocolPXyvI0OM60rEAC9XXzLU68GxvhcQoeEdJ1idYh1b2xgmnUb0NSaKvVV5WvhE0CzW2ifEZrOwpE/u/N5dKr+gDGlD10hGXybgNS9TOIjFpPaN4IUx+wq5usRn6P21oleU/UnUTBytgDHMUr9dVj+KWPkUJOsL0/o/AeNZRzFdPsQzgaae6V6f45brPcOEP0K1Vbt7Zmv5p2eo7xgEYtf1oyncJOahjD9evq1JXK3Hgs+UCJ7X2Cz71oCj5jRSp+2j4sAq0+cLkO/KwR8gSG1+QdRdkpwmHjSAr9MINGX2yLUFVc3hAfG5lW0IZdx9idhcZ8+gokOY64nEXqONo9qhIz1z/0isBPpIrHvvX4zi2rYcRq7GlR0b6scDyF/qkrQOeFM2iUC6DdAzEuNAVQceKOmeNeP8ViITTFLMWb1Vi1gaGXjtgq/T6ODLiU9P1zH9Z7mW74PQgv8Afzb2OAELraPGbqSi6qfpusP4ohz+riuAYk1kchWsHHwQhs1GcHJSX9JizlNPTMNfKfzd05Mz0tOaokpSHvk7XbdyPuy8tSAF4THc9hp1L31yEFoa98aajajpvSLci+XgslcV0jt44aDDerUNoEBWDUntljK/bGr9p/SZNzMrx7lj6RZI/ocsoZz8wqgYVNTLOev/e92jl0I7kQK92QHz8hLYveGtYoyy5UCnSybWu6tjXbbkMPe6Rut08cJfiiuA6HO4I4LG4fZ1XcbrNiMmJ4GmbM7JBO7gMIeMd4KMgCmxxMH8q01vJ7nHzU0VEoOaa9LBbhm5csJ/r9cfbCzV2ALkgjM8XDAGa45WxJPnsPrL6y30Gnd0i5UaEgkdZ9mQ6jD291ZEnDX4U0rOp3jSaNlwZp6PMsNuMW5lIpSfMxC/if5wy0Da+GXJJhi9CdattNxIK35MBpC9qbhmR9zv+e1pCsNb6uTLcTPJANyGap4XbPtCryPj5G4b2rHEHV/31IDLADJ5h0ZMl30hVJYRQ3fI1jIdAQkMJdVnDHBTQowmJuSr+rm1uGxfdJ6R/w7vOXnvSuWIMXjS4JdVW127kC3/5vdC/hCOlLBxI1sci/k0luRGlqbbYPTnhBL";
  zerotier = "1b0c824916";
  public = {
    IPv4 = "194.32.107.228";
    IPv6 = "2a03:94e0:ffff:194:32:107::228";
    IPv6Alt = "2a03:94e0:27ca::1";
  };
  dn42 = {
    IPv4 = "172.22.76.122";
    region = constants.dn42.region.Europe;
  };
}
