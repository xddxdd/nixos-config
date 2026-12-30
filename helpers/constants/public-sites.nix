{ lib, replacedHosts, ... }:
[
  # Public static pages
  # keep-sorted start
  "_default_http"
  "_default_https"
  "api.lantian.pub"
  "autoconfig.lantian.pub"
  "autoconfig.ltn.pw"
  "autoconfig.xuyh0120.win"
  "avatar.lantian.pub"
  "element.lantian.pub"
  "gemini.lantian.pub"
  "gopher.lantian.pub"
  "lab.lantian.pub"
  "lab.xuyh0120.win"
  "lantian.dn42"
  "lantian.neo"
  "lantian.pub"
  "ltn.pw"
  "matrix-livekit.lantian.pub"
  "openpgpkey.lantian.pub"
  "posts.lantian.pub"
  "sip.lantian.pub"
  "tools.lantian.pub"
  "whois.lantian.pub"
  "www.lantian.pub"
  "www.ltn.pw"
  "xn--gmqs02au1c935d.pub"
  "xuyh0120.win"
  # keep-sorted end

  # Has own authentication system
  # keep-sorted start
  "ai-api.xuyh0120.win"
  "at.lantian.pub"
  "attic.xuyh0120.win" # currently showing compromised warning
  "cache.lantian.pub"
  "cal-api.xuyh0120.win"
  "comments.lantian.pub"
  "git.lantian.pub"
  "hydra.lantian.pub"
  "matrix-client.lantian.pub"
  "matrix-federation.lantian.pub"
  # keep-sorted end

  # Intentionally public without authentication
  # keep-sorted start
  "bas.pve-epyc.xuyh0120.win"
  "bsb.colocrossing.xuyh0120.win"
  "flapalerted.lantian.pub"
  "lg.lantian.dn42"
  "lg.lantian.pub"
  # keep-sorted end
]
# 301 redirect vhosts for replaced old host names: serve no content, just redirect
++ (lib.mapAttrsToList (n: _: "*.${n}.xuyh0120.win") replacedHosts)
