{
  tags,
  geo,
  constants,
  ...
}:
{
  index = 1;
  x86ArchLevel = 3;
  tags = with tags; [
    dn42
    public-facing
    server
  ];
  city = geo.cities."CN Hong Kong";
  ssh.ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICsw0l+VJaWGj24VqEq5ZhBISZfD1CXcCXj/v/IGRn6w";
  ssh.mldsa44 = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAZuHZSjpZgcQxiOZSvFs6114KXDmHI0zmuq3tCSZCxg4ibGlM6oe0kOwmDGZDNPkRMvK3h/9fqj4Ja6/Z1SQzgAxpf9cHA0JqMhjiJOQ3TTshcIAVskeGbaKnzqCXLd5uo8Ujz10dvrlZJCMML8/sYGmiXI6KgQdvX0ky7pGlkkuDwM7EJVCcuIWDaqgFP6ecHOcBsxIVQkQKvq9eVreJ4IQKKbTXH/K1D3SQgaNiJp0HhAUrYcoLEV3WRtP7RQggr1mB0jfaaRRHIq6drL31hGQbIVZKeCxqxUl1UZi7twiLpUjiUP15x5CkRPSst5mTSs1C5NdKh7qUjVDFqPbeDBPr7y2EetnUgyvvu1JEtUuczLy9nM2xAKCmCuscTwWMP+elXDYtw6ANYVqGY9lj4a2OelGKXtybEUZ9nCUmasp6BUU3Q6yMq0xDPfHvt+AGKANte+SHzQZxPeu6DrxpdxETZUVUDEwaavHwcAxd6bR8rDx22WawImVzxmxoOpRbgx0yO/cMpV/Usg6bYWGHf8TpgOqL4nSNaH8xmDP5fGqyNt+SeU53qkF4Nnp6uwHuyodylk0+4RIfSfcvo1wAxDu3uVqeP6QWoVLAO4T3D1Ouh8l5+W/BdqskxrhKZDSGQkyvDUlvJJgnvpkibeK1tSJU01yJbDW9kW2w8uR88QlFEvLCSWknujTNrkpSsf3fySDQsYMkzmtwAfAG/KkSsgwl1NP6NoYaTEm2zDYKnbSbYhHNY5MWk3kkd4a+05O7KR53z7rf0sY7tCBeVseLIXTUdjkpcpRwArcXyS2UJjPDe4XNSNd4S7QrkcgMUQKe3sfz5M/jXnunyedyVSQnS3zBkhoLswbzf0URdHaq2Pot1Ul78C9vKAS1Fr4doUigIjRlcMSOdUV1qQ63hbAUhjD2mZa2DiYb5P+8V/yANDk5GGDreJ3Z6skXgXzP6D0yFwPm9j2sr1D0s+gTEAmMQtuUUSrh+Nr9UGtBZV5sinsFEGHazQrVxgLeqAkNWs12Jhx1yCwOOh402ZTTu+iArw6UQC0kUV3OUJwSmyeoyadgVFgpMVulYCUuSCbnZd2tN7Derxw/ezJtHB8tPKeRNGHHXkpNVSs8O1wGvkXHQcNkIXXQvb53pCzhVmDiI43CvB9bmKXqE3tOICNjtdBG8rgfVDrJDKTAf9Kdg02CPb8LIVdzVxJd733vGcrf8dzqz0S3JiK0SFEmwuZJnJIkBUJq8vAFj13bYEGJxsKMXm6EYDOqsyLwjkJ+nrzobcHcl6eNUX05wsFdBufS+x+7FCo7iNNgKt+bYWN/OvV88NoonKb6DZkllzob9R8oVWC+3xhMhWdYIvWYP9e7gEiamOkPNnC2dhSRLZ40S9Wn8VXzEAv8zL+4dsr81Pr/YrFEvrncUiO/bQmi+dMkUUDQbH9ez6uO9S/TlfLAmm0F1LY8P5a41ia/wnzYOCeBvG/ckksTgygc7ewwdqX5pcEgUyjRD7Ilw5+LFTZSNcfx/E4meCkpuh3opw0TZ5nkwlZ5YZpBUe87eRjfasPE/LwPgeAzNuqUV3hx6x+HH2duRlk6acuHwGN0evOyrE9TyeoDzPDFP73EWKhApoigcjvnFrQjpO2c35+lBGzmM5y41Z3Gu0oLQtz6xM4az8y593YhKgYyQEQV6fWc312cCSxcOAwm/qbWg6+wVdNfKT2rUYIhCn2advwoGEIF24WsLqyrjy99sFnjTL6CKlmQiNyJT4UHuAoHQ6hVOThaZnGn+bUsaCd/05WVroynE1Jw8JzM";
  zerotier = "933ea198de";
  public = {
    IPv4 = "2.26.205.141";
    IPv6 = "2a14:67c4:12::c3";
  };
  dn42 = {
    IPv4 = "172.22.76.186";
    region = constants.dn42.region.Asia-E;
  };
}
