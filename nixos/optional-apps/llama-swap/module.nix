{
  config,
  lib,
  pkgs,
  LT,
  ...
}:
let
  llama-server = lib.getExe' (pkgs.llama-cpp.override { cudaSupport = true; }) "llama-server";
  podman = lib.getExe pkgs.podman;
  sglang-image = "docker.io/lmsysorg/sglang:v0.5.6.post2-cu130-amd64-runtime";

  modelType = lib.types.submodule (
    { config, ... }:
    let
      enabled = config.minVramGB <= LT.this.vramGB;
      provisioning = provisioningOf config;
    in
    {
      options = {
        name = lib.mkOption {
          type = lib.types.str;
          description = "Display name.";
        };
        kind = lib.mkOption {
          type = lib.types.enum [
            "llama"
            "maya"
            "sglang"
            "strata"
          ];
          default = "llama";
          description = "Server that runs the model.";
        };
        mode = lib.mkOption {
          type = lib.types.enum [
            "chat"
            "embeddings"
            "rerank"
          ];
          default = "chat";
          description = "Endpoint the model serves.";
        };
        ctxSize = lib.mkOption {
          type = lib.types.int;
          description = "Context size.";
        };
        maxTokens = lib.mkOption {
          type = lib.types.nullOr lib.types.int;
          default = null;
          description = "Largest reply clients ask for, for clients that need it declared.";
        };
        thinking = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "The model emits reasoning content.";
        };
        vision = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "The model accepts images.";
        };
        minVramGB = lib.mkOption {
          type = lib.types.int;
          default = 0;
          description = "Smallest VRAM the model runs in.";
        };
        _cmd = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          readOnly = true;
          description = ''
            Command that runs the model, rendered here from the fields above.
            Null on hosts without the VRAM the model needs.
          '';
        };
        _provision = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          readOnly = true;
          description = ''
            Command that downloads and prepares the model's data, run once per
            host before the model is served. Null for servers that fetch their
            own weights when they start (llama, sglang).
          '';
        };
        _provisionGuard = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          readOnly = true;
          description = ''
            Path (glob) whose existence means the model is already provisioned,
            as a systemd condition, so provisioning runs only when it is missing.
          '';
        };
        hfRepo = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Hugging Face repository (llama kind).";
        };
        quant = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Quantization taken from the repository (llama kind).";
        };
        hfFile = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "File to take from the repository, when it holds several (llama kind).";
        };
        kv = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "KV cache type of both caches (llama kind).";
        };
        ot = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Tensor buffer overrides, as -ot takes them (llama kind).";
        };
        mtp = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "The model ships multi-token prediction draft heads (llama kind).";
        };
        stop = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Stop strings enforced on requests to the model (llama kind).";
        };
        batchSize = lib.mkOption {
          type = lib.types.nullOr lib.types.int;
          default = null;
          description = "Logical batch size (llama kind).";
        };
        ubatchSize = lib.mkOption {
          type = lib.types.nullOr lib.types.int;
          default = null;
          description = "Physical batch size (llama kind).";
        };
        strataFamily = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Family Strata runs the model with (strata kind).";
        };
        strataModel = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Size or build Strata takes from that family's setup (strata kind).";
        };
        strataGpus = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = ''
            Cards to split the model across, as nvidia-smi numbers them, for
            example "all" or "0,1". Null lets Strata pick the card it fits on;
            "all" needs two cards Strata can use together and fails setup on a
            single-card host.
          '';
        };
        mayaModel = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Setup id of the Maya quant to provision: the --model a --setup run takes (maya kind).";
        };
        mayaConfig = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = ''
            The Project Maya config to start, without .json, as the model's setup
            wrote it under data/project-maya: maya- plus the quant's key (maya
            kind).
          '';
        };
        mayaGpus = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = ''
            GPUs Maya splits the model's layers across, as nvidia-smi numbers them
            ("0,2"); null uses every card its config names (maya kind).
          '';
        };
        modelPath = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Model path inside the container (sglang kind).";
        };
      };

      config = {
        _cmd = if enabled then cmdOf config else null;
        _provision = if enabled && provisioning != null then provisioning.command else null;
        _provisionGuard = if enabled && provisioning != null then provisioning.guard else null;
      };
    }
  );

  strataDataDir = "/var/cache/strata/data";
  # only when asked for: "all" fails on a host with a single card to use
  strataGpuFlags = m: lib.optionalString (m.strataGpus != null) "--gpus ${m.strataGpus} ";

  # upstream ships the speed projection's control vector for qwen and coder only
  strataProjectionFlag =
    family:
    {
      qwen = "--experimental-speed-projection on ";
      coder = "--experimental-speed-projection on ";
      swift = "--experimental-speed-projection off ";
      unsloth = "--experimental-speed-projection off ";
    }
    .${family} or "";

  # setup.py names its cache entries <family tag><size>: swift-iq3_s, iq3_s for qwen
  strataConfigOf =
    m:
    lib.toLower "${lib.optionalString (m.strataFamily != "qwen") "${m.strataFamily}-"}${m.strataModel}";

  # flags both the start and the setup take: setup is the same invocation
  # without a server to listen
  strataFlags = m: ''
    --yes --family ${m.strataFamily} --model ${m.strataModel} --backend cuda \
    --source huggingface --context ${toString m.ctxSize} --kv int8 --mtp on --parallel 1 \
    --vision ${if m.vision then "yes" else "no"} ${strataProjectionFlag m.strataFamily}\
    --no-browser ${strataGpuFlags m}--data-dir ${strataDataDir}'';

  provisioningOf =
    m:
    if (m.kind or "llama") == "strata" then
      {
        # setup.py writes strata-<family tag><size>.json under its runtime
        # terminal directory once the model, its pack and its config are ready
        guard = "!/var/cache/strata/runtime/strata/terminal/strata-${strataConfigOf m}.json";
        command = "${lib.getExe pkgs.nur-xddxdd.strata} ${strataFlags m} --no-start";
      }
    else if (m.kind or "llama") == "maya" then
      {
        guard = "!/var/cache/project-maya/data/project-maya/${m.mayaConfig}.json";
        command = ''
          ${lib.getExe pkgs.nur-xddxdd.project-maya} \
          --setup --yes --plain --download-model --model ${m.mayaModel} \
          --models-dir /var/cache/project-maya/models --no-start
        '';
      }
    else
      null;

  cmdOf =
    m:
    let
      kind = m.kind or "llama";
      quant = m.quant or null;
      hfFile = m.hfFile or null;
      kv = m.kv or null;
      ot = m.ot or null;
      mode = m.mode or "chat";
      mtp = m.mtp or false;
      batchSize = m.batchSize or null;
      thinking = m.thinking or false;
      vision = m.vision or false;
    in
    if kind == "llama" then
      lib.concatStringsSep " " (
        [
          llama-server
          "--port \${PORT} --host 127.0.0.1"
          (if quant != null then "--hf-repo ${m.hfRepo}:${quant}" else "--hf-repo ${m.hfRepo}")
        ]
        ++ lib.optional (hfFile != null) "--hf-file ${hfFile}"
        ++ lib.optional (mode == "embeddings") "--embeddings --pooling last"
        ++ lib.optional (mode == "rerank") "--rerank"
        ++ lib.optional (kv != null) "--cache-type-k ${kv} --cache-type-v ${kv}"
        ++ lib.optional (ot != null) "--override-tensor ${ot}"
        ++ lib.optional mtp "--spec-type draft-mtp --spec-draft-n-max 2"
        ++ [
          (
            "--ctx-size ${toString m.ctxSize}"
            + lib.optionalString (
              batchSize != null
            ) " --batch-size ${toString batchSize} --ubatch-size ${toString m.ubatchSize}"
          )
        ]
        ++ lib.optional thinking "--reasoning-preserve"
        ++ lib.optional vision "--image-min-tokens 1024"
      )
    else if kind == "sglang" then
      ''
        ${podman} --remote run --rm --replace --name ''${MODEL_ID} \
        --ipc=host --gpus=all \
        --publish=127.0.0.1:''${PORT}:''${PORT} \
        -e TORCHINDUCTOR_CACHE_DIR=/var/cache/torchinductor \
        -v /var/cache/huggingface:/root/.cache/huggingface \
        -v /var/cache/torchinductor:/var/cache/torchinductor \
        -v ${config.hardware.nvidia.package.stdenv.cc.libc.out}:${config.hardware.nvidia.package.stdenv.cc.libc.out}:ro \
        ${sglang-image} \
        python3 -m sglang.launch_server \
        --attention-backend=fa3 \
        --context-length=${toString m.ctxSize} \
        --disable-overlap \
        --disable-radix-cache \
        --enable-deterministic-inference \
        --enable-metrics \
        --enable-torch-compile \
        --host=0.0.0.0 \
        --mem-fraction-static=0.8 \
        --model-path=${m.modelPath} \
        --port=''${PORT} \
        --quantization=w8a8_int8 \
        --sleep-on-idle
      ''
    else if kind == "strata" then
      ''
        ${lib.getExe pkgs.nur-xddxdd.strata} ${strataFlags m} \
        --host 127.0.0.1 --port ''${PORT}
      ''
    else
      ''
        ${lib.getExe pkgs.nur-xddxdd.project-maya} \
        --config /var/cache/project-maya/data/project-maya/${m.mayaConfig}.json \
        ${lib.optionalString (m.mayaGpus != null) "--gpus ${m.mayaGpus}"} \
        --host 127.0.0.1 --port ''${PORT}
      '';

  registry = {
    # keep-sorted start block=yes
    "ecogpt-humanizer-mini-27b" = {
      name = "EcoHuman Mini 27B";
      hfRepo = "ecogpt/humanizer-mini-27b-GGUF";
      hfFile = "EcoHuman-Mini-27B-Q4_K_M.gguf";
      ctxSize = 4096;
      maxTokens = 4096;
      minVramGB = 24;
    };
    "gemma4-26b-a4b" = {
      name = "Gemma 4 26B A4B";
      hfRepo = "huihui-ai/Huihui-gemma-4-26B-A4B-it-qat-q4_0-unquantized-abliterated-GGUF";
      quant = "Q4_0";
      kv = "q8_0";
      ctxSize = 256000;
      batchSize = 1024;
      ubatchSize = 512;
      maxTokens = 8192;
      minVramGB = 24;
    };
    "glm-5.3-flash" = {
      name = "GLM-5.3-Flash";
      kind = "maya";
      ctxSize = 32768;
      maxTokens = 8192;
      thinking = true;
      vision = true;
      mayaModel = lib.mkDefault "glm-maya-s";
      mayaConfig = lib.mkDefault "maya-maya-s-v2-iq2_xxs";
      # The S24 tier is the one that fits a 24 GB card; a host that runs it names
      # the tier on this entry
      minVramGB = 24;
    };
    "hemmingway-1.5" = {
      name = "Hemmingway 1.5";
      hfRepo = "bartowski/HemmingwayAI_Hemmingway-1.5-GGUF";
      hfFile = "HemmingwayAI_Hemmingway-1.5-Q4_K_M.gguf";
      kv = "q8_0";
      mtp = true;
      ctxSize = 32768;
      maxTokens = 8192;
      thinking = true;
      minVramGB = 24;
    };
    "jialinyyzz-humanizer" = {
      name = "Humanizer 12B";
      hfRepo = "jialinyyzz/humanizer";
      hfFile = "humanizer-12b-Q8_0.gguf";
      ctxSize = 8192;
      maxTokens = 8192;
      minVramGB = 16;
    };
    "nomic-embed-code" = {
      name = "Nomic Embed Code";
      hfRepo = "nomic-ai/nomic-embed-code-GGUF";
      quant = if LT.this.vramGB <= 8 then "Q4_K_M" else "Q8_0";
      mode = "embeddings";
      ctxSize = 8192;
      batchSize = 2048;
      ubatchSize = 2048;
    };
    "qwen3-embedding-0.6b" = {
      name = "Qwen3 Embedding 0.6B";
      hfRepo = "Qwen/Qwen3-Embedding-0.6B-GGUF";
      quant = "F16";
      mode = "embeddings";
      ctxSize = 8192;
      batchSize = 2048;
      ubatchSize = 2048;
    };
    "qwen3-embedding-4b" = {
      name = "Qwen3 Embedding 4B";
      hfRepo = "Qwen/Qwen3-Embedding-4B-GGUF";
      quant = if LT.this.vramGB <= 8 then "Q8_0" else "F16";
      mode = "embeddings";
      ctxSize = 8192;
      batchSize = 2048;
      ubatchSize = 2048;
    };
    "qwen3-embedding-8b" = {
      name = "Qwen3 Embedding 8B";
      hfRepo = "Qwen/Qwen3-Embedding-8B-GGUF";
      quant = "Q8_0";
      mode = "embeddings";
      ctxSize = 8192;
      batchSize = 2048;
      ubatchSize = 2048;
      minVramGB = 24;
    };
    "qwen3-reranker-0.6b" = {
      name = "Qwen3 Reranker 0.6B";
      hfRepo = "mradermacher/Qwen3-Reranker-0.6B-GGUF";
      quant = "F16";
      mode = "rerank";
      ctxSize = 32768;
    };
    "qwen3-reranker-4b" = {
      name = "Qwen3 Reranker 4B";
      hfRepo = "mradermacher/Qwen3-Reranker-4B-GGUF";
      quant = if LT.this.vramGB <= 8 then "Q8_0" else "F16";
      mode = "rerank";
      ctxSize = 32768;
    };
    "qwen3-reranker-8b" = {
      name = "Qwen3 Reranker 8B";
      hfRepo = "QuantFactory/Qwen3-Reranker-8B-GGUF";
      quant = "Q8_0";
      mode = "rerank";
      ctxSize = 32768;
      minVramGB = 24;
    };
    "qwen3.8-27b" = {
      name = "Qwen3.8 27B";
      hfRepo = "huihui-ai/Huihui-Qwen3.8-27B-abliterated-GGUF";
      hfFile = "Huihui-Qwen3.8-27B-abliterated-GSQ-RCO-IQ3_S-mtp.gguf";
      kv = "q4_0";
      mtp = true;
      ctxSize = 200000;
      batchSize = 1024;
      ubatchSize = 512;
      maxTokens = 8192;
      thinking = true;
      vision = true;
      minVramGB = 24;
    };
    "qwen3.8-flash-next" = {
      name = "Qwen3.8 Flash Next";
      kind = "strata";
      # the swift family is the Flash-Next fine-tune, and the strata patch in
      # patches/ downloads its files from huihui-ai's abliterated repack
      strataFamily = "swift";
      # 68 GB of weights: the 3-bit build is what a 24 GB card holds, and a
      # laptop below it reads the 2-bit one's experts from the SSD
      strataModel = if LT.this.vramGB <= 8 then "IQ2_XS" else "IQ3_S";
      ctxSize = 262144;
      maxTokens = 8192;
      thinking = true;
      vision = true;
      minVramGB = 8;
    };
    "qwen4-35b-a3b" = {
      name = "Qwen4 35B A3B";
      kind = "strata";
      # Strata runs Qwen4-35B-A3B on an engine compiled for its own shape (the
      # q4_lite geometry), which the strata package ships as a component; that
      # engine reads the Unsloth GGUF build, and the .strata builds of this
      # family read no pictures on an NVIDIA card yet.
      strataFamily = "qwen4-35b-a3b";
      # 512k of int8 cache leaves the 24 GB card the 3-bit quant, the 48 GB one
      # the 4-bit; below 24 GB the part that does not fit streams from RAM, so an
      # 8 GB card runs the 3-bit too
      strataModel = if LT.this.vramGB <= 24 then "UD-IQ3_XXS" else "UD-Q4_K_XL";
      ctxSize = 524288;
      maxTokens = 8192;
      thinking = true;
      vision = true;
      minVramGB = 8;
    };
    "sakura-14b-qwen2.5-v1.0" = {
      name = "Sakura 14B Qwen2.5 v1.0";
      kind = "sglang";
      modelPath = "reinforce20001/SakuraLLM.Sakura-14B-Qwen2.5-v1.0-W8A8-Int8-V2";
      ctxSize = 4096;
      maxTokens = 2048;
      minVramGB = 24;
    };
    "smaug-humanizer" = {
      name = "Smaug Humanizer 12B";
      hfRepo = "abacusai/Smaug-Humanizer-GGUF";
      hfFile = "Smaug-Humanizer-Q8_0.gguf";
      ctxSize = 8192;
      maxTokens = 8192;
      stop = [ "<end_of_turn>" ];
      minVramGB = 16;
    };
    # keep-sorted end
  };
in
{
  options.lantian.llama-swap.models = lib.mkOption {
    type = lib.types.attrsOf modelType;
    default = { };
    description = ''
      Models available through llama-swap, keyed by model id. The llama-swap
      module serves the entries whose _cmd is not null, and clients that need to
      know the models (pi) read the same entries.
    '';
  };

  # The fields a host may vary are mkDefault above, so its override names only
  # those and the entry keeps the rest.
  config.lantian.llama-swap.models = registry;
}
