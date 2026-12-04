{ tags, geo, ... }:
{
  index = 112;
  x86ArchLevel = 2;
  tags = with tags; [ ];
  hostname = "192.168.0.1";
  cpuThreads = 4;
  manualDeploy = true;
  city = geo.cities."US Bellevue";
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINl+fW7Bw2TqA484dejYWzP71Jsf5G9IndhbAvA2dtKV";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAzcT56xlZcWg8rnPizz2d+u508EqEhCK6lBFb0cZY4X/o/Am4YnfDo++axjOIoT/OHmvNyDpF1QST50vbxLYP4/JT5JhhAxdDD9mHn7bzowl/LxaUQImCDdLIQ3LnMtBL6fnUKTih0kjexREftAFu+1uPACcIF30xAyGa1nCPC3zWplq35vxRtcDY4airNn7odEcyMw16lcohcA7VynltXns8tLmfbds5rcnpll42eOfxRdQBrqctykjGImqm5xkRXspFKIGtrXfJIYglB/foGzI67noqhJN+lO6/i98NERRvN1ayKwgFqu6zeR+Xg6FYvI4UwlrzGOrANQhu6diFn7xZ+i0hnrm2flkNzeRJzAhqLt8r+DKRt7M1IeAZnYo9C/tvj6MIINnVqMpRw/YKgEm4Q7K2TdSywocfBe2yaR+jZQh1MLIYOnlZ7Iyv1d1cxk3PHfUqOjV/L2Olx9aJNQ4GeUbTXxin8zXGBOk8oF7bow83oMyTK6wfY9k8WGxSBcwzpCV0leR7yq2IoHGOJ3fUx/v/vSfTJFe3thLtMjUWSexKKOGKHyf1itocaGc548drNy6gGoHrGUsEyo1DK/Ns2G9mYaIP52li/5zWLK0a5W/bYovLjMlWkHBpt5p2nMTlR2mbqayvq9DhnFuvEhapE9Yp3vtD6CHW+E4OdZfc20f+f+i9mEKT4os2tqrn1mX+nJv08Wq83QQSI3H6U9W8hKUJF0yIhsRMJcfLAWyMg4uKBuOP8ymUuX/bCfmyFzCZ92KK2gjK86VcLqk7ySGuY9hTbhv8RJN63z575R/f5qJvS0S3uwUkU/udFUEH4hjASzcVP+TD3O1Y/kJM/ScKCGurO2q9a/P2VDyPJQJLOVxlkJoQy9sjHofx5Y6CYXdEuO3VZJ6S4Anr1ZlurMs6q5BUvN4rG14X4dOOe1ItBTBtdAXuF7K83+EFWXIcAucnPxZ0ZxC+RVOo0CieNjHg7fUfib1/96N580ZHO3Vvs0uiqrI1ojPpdBTAb6VfRWH700MsH+P6Tdle3wl5FRBclKpW9DXFDpdKF9FdUFMvMQkMwLGAZ7bEr4ezSELwBDn7NkNR88/npgrLIiEOfwfx3UyXx2lc52uZ+/TBheOF/yNwQyX+EJzwLYIclEkdtszI/ejQBM4jGrzMrsrJZjHnygNrHWCfNLnDHUPZB+4/ii0SselL8G1D3YAw2mg338tXCUbMgHZGN1HXU2PMxbKnX9MTUInvoyeyjaZeZCXn7BeYq3DG23RcWtvt5idwTnOp/zoIouN/VnymYNqwcWCyJ+Y+qVpN3g6B4/keMqeYG+rIJntkBVGR8fTDc54sdwNwu/ZASKcUl2tuPBT9AFNwJA/rdDjCTBP9vLB1aWWfjkRzNxizGPI7fa9D1QauGcUtPTMZMNqOleKHXlBEidI4rEhB245WHIa5NhlweFWSiuXYARNHrSSBWb986HIigP2CbwKGMWm1y+ZFO47zEGd2QGuweaAn8f2uI34WFS9HZH1p0MGXj3B07B4SrBwAEyoZyWV/7dypif3lZgzja2pvYtVsskwsQorK/53PkhnxfKC3whzEu3kEseqJCKeXdiTIO/wWFpMxkoImOXJieX+8ia/IqdNa4Ehr+UbP5vYdwZacdPtrobNSWV1TlDC7rJTU0mNElnfxIjhIepVgpEvO9YKpTCdEK6ear6mROyyliLcd8cbXID4UEiuOn0qvhZiVwRm/lTHaAR0JHVpfk/XXdW8WNhNU9bA3sg68wUlqpMlOIZ5f09vx0r+dmdxY";
  zerotier = "2572d756cd";
  interconnect = {
    name = "home-lan";
    IPv4 = "192.168.0.1";
    IPv6 = "2001:470:e997::1";
    internalIPv6Ranges = [ "2001:470:e997::/48" ];
  };
}
