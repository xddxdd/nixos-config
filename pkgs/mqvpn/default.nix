# Temporary package: the release tarball ships the server binary plus its
# libxquic/libmqvpn shared objects, so this wraps the prebuilt build instead of
# compiling the vendored BoringSSL and xquic submodules in the Nix sandbox.
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  libevent,
}:

let
  version = "0.22.0";

  srcs = {
    x86_64-linux = {
      suffix = "amd64";
      hash = "sha256-1+LXHX5B7OxlpjNxM7WkB6/TD0Z79cEfpc9sRWKok4I=";
    };
    aarch64-linux = {
      suffix = "arm64";
      hash = "sha256-RiluAYFQi2gTda8Qk+UOb/PM/Zd23y7fl+med/N9Y1s=";
    };
  };

  src =
    srcs.${stdenv.hostPlatform.system}
      or (throw "mqvpn: unsupported system ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation {
  pname = "mqvpn";
  inherit version;

  src = fetchurl {
    url = "https://github.com/mp0rta/mqvpn/releases/download/v${version}/mqvpn_${version}_${src.suffix}.tar.gz";
    inherit (src) hash;
  };

  # The archive unpacks bin/, lib/, etc/ and more at the top level.
  sourceRoot = ".";

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [
    libevent
    stdenv.cc.cc.lib
  ];

  installPhase = ''
    install -Dm755 bin/mqvpn bin/mqvpnctl -t $out/bin
    install -Dm755 lib/libmqvpn.so.4 lib/libxquic.so -t $out/lib
    ln -s libmqvpn.so.4 $out/lib/libmqvpn.so
  '';

  meta = {
    description = "Multipath QUIC VPN (MASQUE CONNECT-IP) server and client";
    homepage = "https://github.com/mp0rta/mqvpn";
    license = lib.licenses.asl20;
    platforms = builtins.attrNames srcs;
    mainProgram = "mqvpn";
  };
}
