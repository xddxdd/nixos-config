{
  tags,
  geo,
  constants,
  ...
}:
{
  index = 100;
  x86ArchLevel = 4;
  tags = with tags; [
    client
    # cuda
    nix-builder
  ];
  cpuThreads = 16;
  vramGB = 8;
  city = geo.cities."US Bellevue";
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPUYgrPlfni2JuLFq4b9HBqjfgCnH5fzJpaWXBK8SGRm root@lt-hp-omen";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVABJWPWHsLznhj//YR7dI145wsjzeuwy9nRrfYw5h0K/3ogkr8My6ckf68M4yEe2M7iS0WD0tOwWcMnXEv13AwBEc9UeW7zOjXZCbZciX6xI3zJtGJQaoXog+EqBlbDnPyYpwkkSvwoWyKDepngqFg0nwlh/nfNFxGftH6Ss5mVC9JWQXvkwY89ByGzjLxKf2Njf1n3ctHow0QZMQAHCyQEyZOJS14f0gUYlWMqHHllBP66dqPxJkDkD4F7SWvh8wYvxIAZCJ1kVVIi5Tq8H08tT/SNjKnvh/28uaP/a9I1cYK2yUgiNbhOCwQCE/48unlVGgOqMIAaDjwK1O1uLgido2aeau/OCiqPAP/AGcW5WvG4QNTGOKvzgVhHzXeWgLNMaKRRDmRjNY/KKlxnWayp5nse7o90nmq3Y+jxoymXCBQuuqw8XLcF1B2yEbVH6+JCg73CY6G6xfW+T1jVjXCI2/1JY+LNR4kIxfEzyewAEthPaalNNoSh7GikMzuM+UsgdK+0FoAmrIve3Mh3uV3m8skZ/P2m7+rmacM/3W/xynzB2fpP2LLp8em6csfOuNsMthoQ8+LMHBk3cnDmF0/0hsZQxXqwYxZAPtzohVoN4l/txgAMUol6yglleorQMSTuXBtuznrInyyS1rHVNbWDb4dWWpCHpQlF8J52T6dGl6FzX1L8u/mTRvtLOVA/oRwLGAcerQTkxH39J6fxo/KRjAd6J07QHGJNVdNWMf6cM6yRzEzMohlJH//jdmIHUliNMjmXdQNSLdDDewa7KT7cAPejwgQlj5VaeE1hOkHDyNfv3TTouJcklhXxfJHNFPdrbK8+M0Kkxhd1dBrpFARCZDYSvHUgCPIgbzJuGWW8bIM5BGJxIjkKSqdp+eGVyNvfCz0Sc5CM6dva0TlyouUaRpuFP1CMS1r5hOY5YBahVLu37nW9XQm1dguczpq3IYRFl+jz7GCEc8dF6FRrXckz7zuFPJsOZ9maGmIjlGQaqH2rZhMpurbILkkr6O6u1qDQRgOkK8At+KiinQaXCUJqUpfGp4RfRFwge3RHBnQmgK4BQYu+dYWpKKA+uBwDS82at56L43UTpylqwoN2dgaZLsYML9+JulLuoh7rw2dqZvZNAaie/U7YsdhzYAK2T+fZ+d78btxr3EN3zgCapozOYnfd/W6VjD3o3mae3ajIpCTAmC+LUlNvTXOmsbXdS614owaKVAEGMa8+VMVVxtmGva9W5nXkiSxEoIV4hpZPy0YFJgYO+XNuNtgCNay7jvLSxH6ZXTwKKOKR6Al7zH//wf9pRMzB6pz83PLAeewS/+S6aPBq9RBzchDWCeh8aguG/v6iFs7PNomvgM5VCE4IiMPr1xdm/ObMTwCd5qAsNJwCXHhffK5Mwug4ArC4WqpGLa0nDLHHCYJr8JjG1/OVDNlLF6QqFWg762+pKYuGJcz0RLSA9yviskbV97vyYNs39MMoPNtn17Xg5ywXX3CQ7Qct3UHluIkjTZOhVXJDNMNOprAWiibmtfOKYh8x8gb0vkbSDBjXqknjRDEek8Ynci5J/xoPS3oKcBXEZXYrgI11gbYnUjMHLffM7KCb8zGKWwLv1PE9cVHvec0gZSm70/8+RdV2vSuPOfCIbMJtd0oa+ZJbcULGpl3p+UCJvC3WRhZCzjv4bsICp3HguzDMz3f0YCyn9TfvOl6m3zeW+56rMevQDu8fZVZ+3HHuS/bcJjMfLsR6xBr+5WLfFJOf1TJamVHDRgiXgQVXemsBVnwIg4u1Uea0O6ke5OiZmkt";
  hostname = "127.0.0.1";
  zerotier = "d72228138b";
  firewalled = true;
  dn42 = {
    IPv4 = "172.22.76.114";
    region = constants.dn42.region.North-America-E;
  };
}
