{
  tags,
  geo,
  constants,
  ...
}:
{
  index = 3;
  x86ArchLevel = 2;
  tags = with tags; [
    cn-accel
    dn42
    public-facing
    server
  ];
  city = geo.cities."US Los Angeles";
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICfV+vW0y8805c8MuGKwM+1lHWrGlEc+wLz66SzorqYw root@bwg-lax";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAEampDue+Ce0B8pkzuVYRLKYK3sh0Ls1ugB5dC/sIrjjrtB1R9S3X/64q4ejJHdTvbLXtOHT4oO3ZRPV8apSSAQhAPl4YnNgVTsqQaCKuhbAWDIo8Niz9LzXBb4F5ljZvuXPMSufWd/2YvmIpfIyFYuLKae7JCCEaECNsdMBl2KUUsd7r4gHTBeWo21P+aeaPNn9+Xdi4r29khHjnHEF7Ktj6XfqYpl7ftpHjj+PmZiyBGLUok1o92sTObdywRXsqzFW9nsJKvykz4/Me9EDmyDSuaEUq1i+vzDoTiXD8U3tVEyK4NLIEgV0S1Z+I+fgDKG9JPtYP1pm2Jk/BYV4AxfDTiIvYK17t6M84Rm+L4qqm1vu2eDX3LpU5jrSPsUiPfmuK1YtHSArOu6JVe0Q6dhqKjhgriWZoAZ5A9PRymLXgVhouocP5x9wkXIPlOdBlWlAe52f/vyIlj5Kji1zqh68L/v6Y5lhBUy5SpYSF5Ay5RmUtJqxPhCbf59QElkTn/eTRDkTggfj5EoBghvzFBi4yhfT5V6Vt5E8wAR2HkFy5ehlZycPmCsJAtWrQ7+8b94GGfpfLljDT0yq101u4rUQfepqRcrcSzG523/HzZz0N23zIcrhvrtS+F47Ii8bAa74StBJe0FWuwnWAJqaoYWgu/4aYQbmsNpNAxTrnMgmhHsitjoQeJOzbT6OQBATo5Jf7tm/8JWTADxX43QI8l8GtA2Co198acWcBLzPVJ/Ep3+VFwZY2OYorAbC100ZY9Z7Cm48Xd22HW/5pyR5SaOVGfmXKGKWxJCAfMcCvRLY8Vzm6Cp6Y9wQr2ACFEQre9LiDfdAR5q9j56qaEOFRYHWAhpMWgqEJ8vJiFYoeLdX8Zy9SB6XtN9S5UYIqIa8Ch7IRGAmIbjSRtA2jzg/XAHwCR34T3SgE9tU9MgJlU2mxdCFgQWNO2+Mc4OlTN/EZKzUP/3E0/iEE8FkYrvpw4XgpHYXkgifORYWAMYJr69N5cjjRUBfBAFOeUmgfU4HTyTLlGNqLI/m1kd5mZimkuzWrzzhRICy5LB/d/PQSzg/NxbisTbjovV4Aw07F/lmwKGzAtFVoP1us7Ttf+eV0Eubsp7nZ98ntccGCDio7dRZQPBb+3zArxYkpfbAnP0/zXbDOHepi9JzFMuIPQA3FTaaxkhB9C6+kbdQlNPwk2jgZkpaWt+BoFAPdfUFT2AQ3e1Hu2nw+5TCdWIjFdlClbt77k1750S0JYeOdp8NmInUIOKmPESLOtzw+iJ4+5Ts7TRHlg9TJrIrTUqBpHyMC2cfblwN7dp1M4kbogjaPcDt7mxAN1uRnOCOods/t05y/jIZjTl/suJ7BFbe8bU/AKHeKyWmJPR3BC6sMXRwvWiQQmU/ztWDn8tMoHI710J3pRoVqqzKxG47d3SVf0TDAQMPAINavKObzVn+rGYqIgCQsg4N054DgRmAP3tRu+Pxdldr78zAmNtahjxY/IDSnMrUVru4M7zz+LG4gQWgMlyJ+YSDAmgtbX7gJs9glzOSH9Kus/EXkOhejp0C/BsB4eN5/YtXVqvu28XZp7qft7CUyXu2120bZu3aWX8XgdZVrdC59OeI0xLGbE6y6mAM3XPkHftBnQelkMZMRvgU1/nNVo06wATWwCEUwz7xESNexvZgAfd1HLiMFXyNHisRg2kNIbQKCWkjYj7m52c7vQ7qgcYr3PmOjgGXRHEH+VFl8sgRvwa/FD2UDnhM5roEXfQv7om+tbr3r3ZNzthU37/uYOOEaEqD33KUPuNxeNw3X";
  zerotier = "a5bfc7d835";
  public = {
    IPv4 = "64.64.231.82";
    IPv6 = "2607:8700:5501:574f::2";
  };
  dn42 = {
    IPv4 = "172.22.76.185";
    region = constants.dn42.region.North-America-W;
  };
}
