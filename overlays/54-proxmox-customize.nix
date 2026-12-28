_: final: prev: {
  proxmox-widget-toolkit = prev.proxmox-widget-toolkit.overrideAttrs (old: {
    postFixup = (old.postFixup or "") + ''
      sed -i -e "/data\.status/ s/!//" -e "/data\.status/ s/active/NoMoreNagging/" $out/share/javascript/proxmox-widget-toolkit/proxmoxlib.js
      grep -q NoMoreNagging $out/share/javascript/proxmox-widget-toolkit/proxmoxlib.js
    '';
  });
  pve-docs = prev.pve-docs.override {
    asciidoc = prev.asciidoc // {
      # PVE passes its dblatex wrapper here; set metadata before getExe uses it.
      override =
        args:
        prev.asciidoc.override (
          args
          // {
            dblatexFull = args.dblatexFull.overrideAttrs {
              meta.mainProgram = "dblatex";
            };
          }
        );
    };
  };
  pve-qemu-server = prev.pve-qemu-server.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ../patches/pve-virtiofs-force-inode-handles.patch
    ];
  });

  # Host gcc-16 emits new warnings (unused-but-set-variable in StringFuncs.c,
  # discarded-qualifiers in EfiRom.c, ...) that BaseTools' -Wall -Werror turns
  # into errors; BaseTools are host-only build tools, keep warnings but not
  # -Werror for them
  pve-edk2-firmware = prev.pve-edk2-firmware.overrideAttrs (old: {
    NIX_CFLAGS_COMPILE = (old.NIX_CFLAGS_COMPILE or "") + " -Wno-error";
  });

  # proxmox-nixos replaces the installPhase of font-awesome_4 and expects
  # css/fonts/less at the source root, but nixpkgs now sets sourceRoot
  # to source/fonts
  font-awesome_4 = prev.font-awesome_4.overrideAttrs {
    sourceRoot = "source";
  };

  # proxmox-nixos's own mimebase32 conflicts with nixpkgs MIMEBase32
  # (pulled in by URI >= 5.36) in pve-common's perl env
  mimebase32 = prev.perl5.pkgs.MIMEBase32;

  # nixpkgs' Cargo hook forbids building system libraries internally, but
  # zstd-sys needs pkg-config to find them.  nettle-sys needs nettle 3.x's PGP
  # headers and bindgen, which nettle 4.0 no longer ships.
  pve-rs = (prev.pve-rs.override { nettle = final.nettle_3; }).overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.pkg-config ];
    buildInputs = (old.buildInputs or [ ]) ++ [ final.zstd ];
  });
  proxmox-backup-client = prev.proxmox-backup-client.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.pkg-config ];
    buildInputs = (old.buildInputs or [ ]) ++ [ final.zstd ];
  });
}
