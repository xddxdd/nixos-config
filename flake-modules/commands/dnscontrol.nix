{
  pkgs,
  lib,
  inputs,
  ...
}:
let
  secret = import ../../helpers/fn/secret.nix { inherit pkgs lib inputs; };
in
''
  set -euxo pipefail

  CURR_DIR="$(pwd)"

  TEMP_DIR="$(mktemp -d /tmp/dns.XXXXXXXX)"
  nix build .#dnscontrol-config -o "$TEMP_DIR/dnsconfig.js"

  if [ -d "$CURR_DIR/zones" ]; then
    cp -r "$CURR_DIR/zones" "$TEMP_DIR/zones"
  fi

  ${lib.getExe pkgs.sops} decrypt \
    --extract '["dnscontrol"]' \
    --output "$TEMP_DIR/creds.json" \
    "${secret "dnscontrol.yaml"}"
  mkdir -p "$TEMP_DIR/zones"

  cd "$TEMP_DIR"
  ${lib.getExe pkgs.dnscontrol} $* && RET=0 || RET=$?
  rm -rf "$CURR_DIR/zones"
  mv "$TEMP_DIR/zones" "$CURR_DIR/zones"

  cd "$CURR_DIR"
  rm -rf "$TEMP_DIR"
  exit $RET
''
