{ tags, geo, ... }:
{
  index = 110;
  x86ArchLevel = 2;
  tags = with tags; [ ];
  hostname = "192.168.0.9";
  cpuThreads = 4;
  city = geo.cities."US Bellevue";
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIInAD9aw3Y8tSGIAU+rkDMBSjbPItd1e2cgQ9O7CPFfw";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAS9UNhphSRUg1dkCeYK8fbkqrH8pbPvE8UPm7zrp7FOmw3Jv7l9+b5/jYxjxa+jm2Ylhw4Fyyr7Nqqf5QPWJ9EY2bddT5eW1+e90d+yol6e5lk/VItN6KIzjT2a3VvhUvA4nZaMusw8sT/roYVihbpTBnqZ7ALUD26o6IQQ7Qn73pap9GvsGjT4thNYO6OfdFbY6CJRp3v3rmWZn1i8Rg5zye1rD7MvKpIA8J3bhfKiM0OmxzLRGv86d6w7MMXCvoEsKybCLbJ28WZ7pJ+rVaTzCpsmyPoNaEU+en1v3VxTtDGwRQaUlaq42f8yuTNsOcjSdpz5uJpl9yjQQgbG/Km8ecEBH56naFX4u4ethHaueMF8tJKvVmffLqj52b0kd+z4jAmBZGY138dkOJKuY4Vy0LRGgKmDCQg3NxIxN+UWWfzLWMAxrmNPO/6Is3uKeCkTUo6PAy84lkQEHkp9MY54RQe6xZicaLD4R5fqBpESlHwV8+zbUfNOQh9AaR8nY4ItsjK758RmUuKk39+BijGlKvCcsUwFQEk8/MqpkLWKxge5miBRPoKZewqSUn6CJZ35KbDLO3M1aLcmOfRoNathggZE8z8H4lR5SNog7B5ZYwlwxmTWsi3sWVQOZGWCtRTrk1TQgiIh9jfaB2wLmayYbGcWWB2UJ0M/+Z0OiCkYsGvkbnUnmKFdsD7YEd4/3yCf/1Cu8JA7SCeFoIcD4Avvba9GgmKcodlcZuPz1+T+48HdAz0Ie54/uaiqMtl2Cxy+iQK5q0fjAbR6ph0rHyH2MV/5fB4iuvLfOLabrVW4rww1UTLbThqSvajR41SvWccz2OUNwyWuqyx5RxszF6NySHQCRLzNiiNcemy9TzRdUjqxdPQi7G/2wRmaV80JE5gVfJbDn5vBooOAh4y+/rDxUOIzhnTdjHPTgLDo+nOVNtYeetFLb3TlY+8zBzLsrpUza97m65baryhNriyplej2I+ysdTbeB4E6P/7E67QraETGARiWqYMQYFfTr8LLKvR3yydFbi+pdEiJ5C/7+Am/OxTvXnl6ISXjIQcHZ1oawiPAMmsIEfZ5G+dQxSPeuMOuMArMwop/Egcua/ipRzpnGq9uifYhQofbwOh4+FfUVarWxBEUuwgf9P+trIBXDj4DwUuOAryYF8J2W1+iMTpbLj9+P9PUMwIEaojfTb03m+PRf0p+50UackLyrit0AAMTWUSzRfrifIKLSsCb1eHd1DKOgLyGuB4IZGZJLbYZ6lk1Fj7DWsluKP+bQBBIVMvEpMm27pPvfYrsHd7WfKJRl0F1uyUKIM4/8gMKh0zAMCTYy1f7/zIoJ3NAXu/3wTMrSRx/I5tLXXVajDwfOjTySaxwVejGiut1Gg8KMDCXC8blK9sS5UUIYeFaEVGcKJBtULrJ+DTkJe7KNF5HEsNEN1ld5mXwtL/ZnHD35FN+0M6wOyx5RZjEVMS3Uh82RvMlC48YnI1xtn2qo8h2OWvNiMfNDIqvgbXzmlGgivn7CD312F+6WiIi3nQeJx4VJvy1phNoKx/3lTK12zA673crP8hjXVWU01MROfpzEYeuQNC/J3j4fPK4RBkSrJkDtLcKbVh9Uu8lGDKg2R2CnAvzbQX6/PAwnG2s6np1iDxhrl0gaHOvA2ZlAYANiPOW5WVD0Y5UhRCWVP6K1Fn497XGQT/TXssywIddkzeyBHuz+fvJgTIwqe0qMDZFjFzmyNiLH0wuNW1Uyx2Sm+LoSEGOB3/Qh+whcOKnzLwe7D0csA9yBUWbv/i1H9/HXxl1HK";
  zerotier = "4f0273241a";
  firewalled = true;
  interconnect = {
    name = "home-lan";
    IPv4 = "192.168.0.9";
    IPv6 = "2001:470:e997::9";
    internalIPv6Ranges = [ "2001:470:e997::/48" ];
  };
}
