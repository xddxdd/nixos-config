{
  pkgs,
  lib,
  LT,
  ...
}:
let
  # Patched cli-proxy-api (numtide/llm-agents.nix):
  # A provider prefix makes the prefixed ID the only registered model name, so
  # bare upstream names are never listed or routed. Two providers therefore
  # cannot share one registry entry when a provider's model name happens to
  # equal another provider's prefix plus model name.
  # doCheck is off because upstream tests assert that bare names stay registered.
  # The second patch raises the default Codex template context window to 1M for
  # models without their own metadata.
  cli-proxy-api = pkgs.llm-agents.cli-proxy-api.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ../../patches/cliproxyapi-prefix-only-models.patch
      ../../patches/cliproxyapi-default-context-1m.patch
    ];
    doCheck = false;
    doInstallCheck = false;
  });

  # astrlink-guard weights for cpa-reductant, pinned to the revision the plugin
  # verifies them against (guard.PinnedFiles).
  guardBase = "https://huggingface.co/QuantumNous/astrlink-guard/resolve/7216b6a3b897ef903d4b1ba367ae6fb95b0fa5e4/int8";
  cpa-reductant-model = pkgs.linkFarm "cpa-reductant-model" [
    {
      name = "model_int8.onnx";
      path = pkgs.fetchurl {
        url = "${guardBase}/model_int8.onnx";
        hash = "sha256-CgcNMRNhXjO6O4TWvUhvZjo3fATEsFbnOBcyF59Rgyo=";
      };
    }
    {
      name = "model_int8.onnx_data";
      path = pkgs.fetchurl {
        url = "${guardBase}/model_int8.onnx_data";
        hash = "sha256-C6NCFs7q0B4K4t/Y5G1Stn567oCwT3Itm3WGE6kcAGc=";
      };
    }
    {
      name = "tokenizer.json";
      path = pkgs.fetchurl {
        url = "${guardBase}/tokenizer.json";
        hash = "sha256-DPOyNe8SVlgBWmyAJqX+bygIi/glEBqZDsGKECAP7vQ=";
      };
    }
  ];

  # PP-OCR weights for cpa-reductant's opt-in inline image masking, pinned to
  # the revisions the plugin verifies them against (ppocr.PinnedFiles).
  ocrDetBase = "https://huggingface.co/PaddlePaddle/PP-OCRv6_small_det_onnx/resolve/28fe5895c24fd108c19eb3e8479f4ab385fbfc62";
  ocrRecBase = "https://huggingface.co/PaddlePaddle/PP-OCRv6_small_rec_onnx/resolve/b8f84f0b80c529de40b4fbb3544b84fa7233a513";
  cpa-reductant-ocr = pkgs.linkFarm "cpa-reductant-ocr" [
    {
      name = "det.onnx";
      path = pkgs.fetchurl {
        url = "${ocrDetBase}/inference.onnx";
        hash = "sha256-1z4AWLeoCGu9V/PRC4vNT/lTY/Z+BuJ2K16BT+nJQQ4=";
      };
    }
    {
      name = "rec.onnx";
      path = pkgs.fetchurl {
        url = "${ocrRecBase}/inference.onnx";
        hash = "sha256-VDX9dHyeDv4VqW0LN41b0VfpSS7Y/YDt8I8w0C+iRjQ=";
      };
    }
    {
      name = "rec.yml";
      path = pkgs.fetchurl {
        url = "${ocrRecBase}/inference.yml";
        hash = "sha256-qweGcbtJ8GIo6tzNNPG7UB4Vf3oEcJX/uUO6gVEsd9E=";
      };
    }
  ];
in
{
  systemd.services.cliproxyapi = {
    description = "CLIProxyAPI";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];

    preStart = ''
      for plugin in ${pkgs.cliproxyapi-plugins}/*${pkgs.stdenv.hostPlatform.extensions.sharedLibrary}; do
        ${lib.getExe' pkgs.coreutils "install"} -Dm755 "$plugin" "/var/lib/cliproxyapi/plugins/${pkgs.stdenv.hostPlatform.go.GOOS}/${pkgs.stdenv.hostPlatform.go.GOARCH}/''${plugin##*/}"
      done
    '';

    serviceConfig = {
      ExecStart = lib.getExe cli-proxy-api;
      Restart = "always";
      RestartSec = "3";

      StateDirectory = "cliproxyapi";
      WorkingDirectory = "/var/lib/cliproxyapi";

      User = "cliproxyapi";
      Group = "cliproxyapi";
    };

    environment.CPA_REDUCTANT_MODEL_DIR = "${cpa-reductant-model}";
    environment.CPA_REDUCTANT_OCR_DIR = "${cpa-reductant-ocr}";
    confinement.packages = [
      pkgs.cliproxyapi-plugins
      pkgs.coreutils
    ];
  };
  lantian.harden.cliproxyapi = {
    enable = true;
    enableTripwire = true;
  };

  users.users.cliproxyapi = {
    group = "cliproxyapi";
    isSystemUser = true;
  };
  users.groups.cliproxyapi.members = [ "nginx" ];

  lantian.nginxVhosts = {
    "ai-api.xuyh0120.win" = {
      locations = {
        "/".return = "404";
        "/v1/" = {
          proxyPass = "http://127.0.0.1:${LT.portStr.CLIProxyAPI}";
          proxyNoTimeout = true;
          proxyOverrideHost = "localhost";
        };
      };

      accessibleBy = "public";
      sslCertificate = "lets-encrypt-xuyh0120.win";
      noIndex.enable = true;
    };
    "cliproxyapi.xuyh0120.win" = {
      locations = {
        "/" = {
          proxyPass = "http://127.0.0.1:${LT.portStr.CLIProxyAPI}";
          proxyNoTimeout = true;
          proxyOverrideHost = "localhost";
        };
        "= /".return = "302 /management.html";

        # Installing a plugin is also how it gets updated, and plugins are
        # deployed by Nix, so both management API versions reject the install
        # route instead of letting a panel session overwrite plugin binaries.
        "~ ^/v0/management/plugin-store/[^/]+/install$".return = "418";
        "~ ^/v8/management/plugins/store/[^/]+/install$".return = "418";

        # Uninstalling deletes the binary, which the next Nix deployment would
        # only restore. These paths carry nothing but the DELETE route today,
        # except the v8 store listing, which has the same /plugins/<id> shape
        # and is excluded by lookahead so browsing the catalog keeps working.
        "~ ^/v0/management/plugins/[^/]+$".return = "418";
        "~ ^/v8/management/plugins/(?!store$)[^/]+$".return = "418";
      };

      accessibleBy = "private";
      sslCertificate = "lets-encrypt-xuyh0120.win";
      noIndex.enable = true;
    };
  };
}
