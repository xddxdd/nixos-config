{
  stdenv,
  python3,
  zlib,
}:
firefox:
assert stdenv.hostPlatform.system == "x86_64-linux";
# Scan the final wrapper's libxul path, including NixOS's Firefox overrides.
firefox.overrideAttrs (old: {
  nativeBuildInputs = old.nativeBuildInputs ++ [ (python3.withPackages (ps: [ ps.pyelftools ])) ];
  buildInputs = old.buildInputs ++ [ zlib ];
  makeWrapperArgs = old.makeWrapperArgs ++ [
    "--set"
    "LD_AUDIT"
    "${placeholder "out"}/lib/patch.so"
  ];
  buildCommand = old.buildCommand + ''
    cd "$NIX_BUILD_TOP"
    python ${./scan.py} "$out/lib/firefox/libxul.so" > sites.h
    $CC -O2 -shared -fPIC -Wall -Wextra -Werror -Wl,-z,now,-z,relro \
      -I. ${./patch.c} -o "$out/lib/patch.so"
  '';
})
