{
  tags,
  geo,
  constants,
  ...
}:
{
  index = 10;
  x86ArchLevel = 2;
  tags = with tags; [
    cn-accel
    public-facing
    server
  ];
  city = geo.cities."US Seattle";
  cpuThreads = 2;
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIP3zpIbcutFqoXYWsPttYqkyJgSYYv/3Nkcp65fBecbm root@v-ps-sea";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAp20jxZh+YfO7WWxHiuQkUVRUuJOYgV7z88U905GlCe3N0sN0Z2Z1EfvIKZ0bRNHxGKh/yeyZmqP8OewHvePAHNZay2hZF4M+ObwnFbpqCNiLNnO46/n4A7Mf/2VjQKjPPBdzOtXHlHLN0MeSqrp2AjRO2iNypP0At1hql91G1HhrvQ43iP/KaKPst0wzPSGEN2YpNesPqEWxaJD4HvrfLpmcn7LmA8VBNV7CMpZn0+8MBCJakXyPEjIgmoM7AxZddCwXeInHDuNOG2CdLcrOrcl50eZ4dzW5jLjpuhSHaXeOueX2BO16I5X8m830lfjnrFjLX3Z0lsQ2shPpPUilaXvIzacLQMKnBfLbfQEV2S0rovrZm2cnHV2YaFZerCJUtV3UF6oucOV8DTuYlU1oOoKvYyVBzOIKDeVkR8L+TGeJRWLKy/+o007cZfyFPOTij8TeMmgr2b14y6VsgVgGYwU8uFtAyj+cOvngVt9/n+kvIsDXqqWF/pIHUrKkB0WsFz7iMhgWGBC1kkYMkU1zHTOc4X7sp4Lsybd9UFrJl03QWwvmVkStSRWiTinDD55QA/FaScHwPYlC4JidbMCpKpAs4+YwHlp3XcXH6BXMaly3UP4Muk5haW/atVA+d/ZXK05njd9R/DoT0cPARLGak8Kro/e06SXZhHO/0U4GUZeLh4CodmxNaP02us+luMSz1ZABIMi4IkxH3Q6AhNXHCIcToRydql7BoeSOuTmHrvNDKg/wROTpfO+DxN2GXzeKkTXkcekDwmYhFg62fBiv3ocOZf1+F8rXih9p0W7J3Jg02XWRZYxKn9bJNe8fvt4t2VDL+i5EirQP0gqB6hbfXWmAUeAFQ/9soCm7LOv3uV660XMhJBylW+ou89tK5R9hxTq3q+Y/eKHRx0Q4aOfDX0QaIYVb0JNHw2OaG+VvJ5NCEFu1gJ+VHL+fQheaf6Iot06u6rtszR3mUtzdcomMUPUtSdl23Rg1X6o1Fil+LQ15/sFwfFgzOU8X+Lp4oUUIJl2xzDvGpvHfJGvkJpLAaPz7ZrhzY0flM/bPdDMEocCmk7ELzUSDzYXoX6poVhbohpamdV0f3yoa0ApfNRniNzN1R3HNCyfWatfrKWPAS6ey3+LU71+34Vc+uy7dP1tgOeoW6el4jXvztMSl39Xv2t1PYaDrIfpuyjSf/KAQZ8h/lcEsUN/t3JHXTKhcJu6dZ439n6erWLTvSR0bKwwaj3aNHNqAUYR1KWBodCkaciQnI1fS8j9CdQnlCeETwhCKH75l6k7fcnXCHZ3FcEPozGaESkW0NMq94XsashpT3OoD/2lSNXSzpfYNc43HzECebQpnTgDIsdjTvwWsbiMQvaiiOuQfMGiui+ukwCLR3PVnxPkY90wbb1QXE98Wje2grAfQ3LglVTBrxvkW9HR9GsLUzaQs3iuKBAVOnNWZDhHEQWNBN7xaiSgI3CRdJb47hx23O/eubXP/wd7fJJ9ks4zZZD/MfhLcx1R5bXUE9ITpiI2Qfh8qDFifOuoDWTVJzPcNofXjof9XvKA4SZTN9xbbzC3MZpekGJgCDxPXSzdpPtKGh6lxxzimfKkit74ci/AtUZs/xnirIELknr540O7QaMVhZbPIoj2r4PLzGCxGxZlcIbNbclKyQ0sJ4u87Fjt9BQO3cRxnddpIgJEpwGTpM+m8oUYs15X67j4NibuTAEjuQQXh+zE4wgUxPTUL63s0o1T58UJTwmN40Nk8ZoDO2OWbX4mUpwVUfW5kNqHlij0tkRUHIEiT+3Zw3odj";
  zerotier = "93c4e6fa67";
  public = {
    IPv4 = "23.145.48.11";
    IPv6 = "2605:3a40:4::142";
  };
  dn42 = {
    IPv4 = "172.22.76.120";
    region = constants.dn42.region.North-America-W;
  };
}
