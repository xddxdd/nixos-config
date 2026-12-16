{
  pkgs,
  lib,
  config,
  LT,
  utils,
  ...
}:
let
  # mcp.yaml is encrypted only for this host and the user recovery key.
  credentialed = config.networking.hostName == "lt-hp-omen";

  proxyUrl = "http://127.0.0.1:${LT.portStr.MCPProxy}";

  upstreamServers = {
    # keep-sorted start block=yes
    deepwiki = {
      transportType = "streamable-http";
      url = "https://mcp.deepwiki.com/mcp";
    };
    lantian-rag = {
      transportType = "streamable-http";
      url = "https://rag.pve-epyc.xuyh0120.win/mcp";
    };
    mdn = {
      transportType = "streamable-http";
      url = "https://mcp.mdn.mozilla.net/";
    };
    nixos = {
      command = "uvx";
      args = [
        "--with=mcp<2"
        "mcp-nixos"
      ];
    };
    weather = {
      command = "npx";
      args = [
        "-y"
        "@dangahagan/weather-mcp@latest"
      ];
      env = {
        ENABLED_TOOLS = "full";
      };
    };
    # keep-sorted end
  }
  // lib.optionalAttrs credentialed {
    browseros = {
      transportType = "streamable-http";
      url = "http://127.0.0.1:9000/mcp";
    };
    caldav = {
      command = "npx";
      args = [
        "-y"
        "@ni-c/caldav-mcp"
      ];
      env = {
        CALDAV_URL = {
          _secret = config.sops.secrets."mcp-caldav-calendar-url".path;
        };
        CALDAV_TOKEN = "unused";
      };
    };
    composio = {
      transportType = "streamable-http";
      url = "https://connect.composio.dev/mcp";
      headers = {
        "x-consumer-api-key" = {
          _secret = config.sops.secrets."mcp-composio-api-key".path;
        };
      };
    };
    context7 = {
      command = "npx";
      args = [
        "-y"
        "@upstash/context7-mcp@latest"
      ];
      env.CONTEXT7_API_KEY = {
        _secret = config.sops.secrets."mcp-context7-api-key".path;
      };
    };
    exa = {
      transportType = "streamable-http";
      url = "https://mcp.exa.ai/mcp?tools=web_search_exa,web_fetch_exa,web_search_advanced_exa";
      headers.Authorization = {
        _secret = config.sops.templates.mcp-exa-authorization.path;
      };
    };
    firecrawl = {
      command = "npx";
      args = [
        "-y"
        "firecrawl-mcp"
      ];
      env.FIRECRAWL_API_KEY = {
        _secret = config.sops.secrets."mcp-firecrawl-api-key".path;
      };
    };
    flightaware = {
      command = "uvx";
      args = [
        "--with=mcp<2"
        "--with=hishel<2"
        "flightaware-mcp"
      ];
      env = {
        AEROAPI_KEY = {
          _secret = config.sops.secrets."mcp-flightaware-api-key".path;
        };
        HISHEL_CACHE_PATH = "/tmp/mcp-flightaware-cache.db";
      };
    };
    gitea = {
      command = lib.getExe pkgs.gitea-mcp-server;
      args = [
        "-t"
        "stdio"
      ];
      env = {
        GITEA_HOST = "https://git.lantian.pub";
        GITEA_ACCESS_TOKEN = {
          _secret = config.sops.secrets."mcp-gitea-api-key".path;
        };
      };
    };
    google-maps = {
      command = "npx";
      args = [
        "-y"
        "@modelcontextprotocol/server-google-maps"
      ];
      env.GOOGLE_MAPS_API_KEY = {
        _secret = config.sops.secrets."mcp-google-maps-api-key".path;
      };
    };
    national-park-service = {
      command = "npx";
      args = [
        "-y"
        "mcp-server-nationalparks"
      ];
      env.NPS_API_KEY = {
        _secret = config.sops.secrets."mcp-national-park-service-api-key".path;
      };
    };
    tavily = {
      transportType = "streamable-http";
      url = "https://mcp.tavily.com/mcp";
      headers.Authorization = {
        _secret = config.sops.templates.mcp-tavily-authorization.path;
      };
    };
  }
  // lib.optionalAttrs config.virtualisation.libvirtd.enable {
    libvirt = {
      command = lib.getExe pkgs.mcp-libvirt;
      env.LIBVIRT_DEFAULT_URI = "qemu+unix:///system?socket=/run/libvirt/libvirt-sock";
    };
  };

  proxyConfigFile = "/tmp/mcp-proxy-config.json";

  jqSecrets =
    utils.genJqSecretsReplacement
      {
        loadCredential = true;
      }
      {
        mcpProxy = {
          baseURL = proxyUrl;
          addr = "127.0.0.1:${LT.portStr.MCPProxy}";
          name = "MCP Proxy";
          version = pkgs.nur-xddxdd.tbxark-mcp-proxy.version;
          type = "streamable-http";
          options.autoReconnect = true;
        };
        mcpServers = upstreamServers;
      }
      proxyConfigFile;
in
{
  options.lantian.mcp = {
    mcpServers = lib.mkOption {
      type = lib.types.attrs;
      default = { };
    };
    mcpJsonFile = lib.mkOption {
      readOnly = true;
      default = pkgs.writeText "mcp.json" (
        builtins.toJSON {
          inherit (config.lantian.mcp) mcpServers;
        }
      );
    };
  };

  config = {
    sops.secrets = lib.mkIf credentialed {
      mcp-composio-api-key.sopsFile = LT.secret "mcp.yaml";
      mcp-context7-api-key.sopsFile = LT.secret "mcp.yaml";
      mcp-exa-api-key.sopsFile = LT.secret "mcp.yaml";
      mcp-firecrawl-api-key.sopsFile = LT.secret "mcp.yaml";
      mcp-flightaware-api-key.sopsFile = LT.secret "mcp.yaml";
      mcp-gitea-api-key.sopsFile = LT.secret "mcp.yaml";
      mcp-google-maps-api-key.sopsFile = LT.secret "mcp.yaml";
      mcp-national-park-service-api-key.sopsFile = LT.secret "mcp.yaml";
      mcp-tavily-api-key.sopsFile = LT.secret "mcp.yaml";
      mcp-caldav-calendar-url.sopsFile = LT.secret "mcp.yaml";
    };
    sops.templates = lib.mkIf credentialed {
      mcp-exa-authorization.content = "Bearer ${config.sops.placeholder.mcp-exa-api-key}";
      mcp-tavily-authorization.content = "Bearer ${config.sops.placeholder.mcp-tavily-api-key}";
    };
    lantian.mcp.mcpServers = lib.mapAttrs (name: _: {
      type = "streamable-http";
      url = "${proxyUrl}/${name}/mcp";
    }) upstreamServers;

    systemd.services.mcp-proxy = {
      description = "MCP Proxy";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ] ++ lib.optional credentialed "sops-install-secrets.service";
      wants = [ "network-online.target" ];
      requires = lib.optional credentialed "sops-install-secrets.service";
      environment = {
        HOME = "/home/lantian";
      };
      path = [
        pkgs.bash
        pkgs.nodejs
        pkgs.python3
        pkgs.uv
      ];
      confinement.packages = [
        pkgs.bash
        pkgs.nodejs
        pkgs.python3
        pkgs.uv
      ];
      serviceConfig = {
        User = "lantian";
        Group = "lantian";
        ExecStart = "${lib.getExe pkgs.nur-xddxdd.tbxark-mcp-proxy} -config ${proxyConfigFile}";
        ExecStartPre = pkgs.writeShellScript "mcp-proxy-config" (
          ''
            umask 077
          ''
          + jqSecrets.script
        );
        LoadCredential = jqSecrets.credentials;
        Restart = "on-failure";
        RestartSec = "5s";
        ProtectHome = false;
        # Node.js V8 JIT needs writable executable memory for npx servers.
        MemoryDenyWriteExecute = false;
        BindPaths = [
          "/home/lantian"
          "-/run/libvirt"
        ];
        BindReadOnlyPaths = [
          "${pkgs.coreutils}/bin/env:/usr/bin/env"
        ];
      };
    };

    lantian.harden.mcp-proxy.enable = true;
  };
}
