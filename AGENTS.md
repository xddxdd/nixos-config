# Lan Tian's NixOS Configuration

## 文档范围

本文件仅记录项目通用规则、目录结构和开发流程。禁止添加或恢复具体应用、服务或模块的配置细节、选项说明、实现细节及主机部署记录；此类内容应放在对应代码或专属文档中，不得因功能新增或变更而补充到本文件。

## 项目概述

这是一个基于 Nix Flakes 的 NixOS 配置项目，用于管理多台主机的系统配置。项目采用模块化设计，支持服务器、客户端和最小化三种配置类型，集成了大量自定义包、覆盖层和补丁。

### 核心特性

- **多主机管理**：支持 x86_64-linux 和 aarch64-linux 两种架构
- **模块化设计**：通过标签系统灵活组合功能模块
- **自定义包**：包含 Rust 编写的自定义工具
- **DNS 管理**：使用 DNSControl 管理 DNS 记录
- **部署工具**：支持 Colmena 批量部署

## 目录结构

```
.
├── .github/               # GitHub Actions 工作流
├── flake.nix              # Flake 入口文件
├── flake.lock             # Flake 锁文件
├── Makefile               # 构建命令
├── nvfetcher.toml         # 包版本管理配置
├── dns/                   # DNS 配置
├── flake-modules/         # Flake 模块
├── helpers/               # 辅助函数和常量
├── home/                  # Home Manager 配置
├── hosts/                 # 主机配置
├── nixos/                 # NixOS 模块
├── overlays/              # Nixpkgs 覆盖层
├── patches/               # 软件补丁
├── pkgs/                  # 自定义包
└── tools/                 # 辅助工具脚本
```

## 关键文件说明

### flake.nix

Flake 入口文件，定义了：

- **inputs**：所有外部依赖，包括 nixpkgs、home-manager、sops-nix、colmena 等 30+ 个输入
- **outputs**：使用 flake-parts 组织输出，导入 flake-modules 下的模块
- **系统支持**：x86_64-linux 和 aarch64-linux

### flake.lock

锁定所有输入的版本，确保可重现构建。

flake.lock 的标准格式：顶层 `"root"` 键是一个字符串，指向 `"nodes"` 中根 Flake 的输入集合（节点名通常也叫 `root`）；每个节点的 `inputs` 把输入名映射到另一个锁定节点。

**注意：根 Flake 的 `nixpkgs` 输入未必对应名为 `nixpkgs` 的节点**。本仓库中根输入 `nixpkgs` 映射到节点 `nixpkgs_2`，而名为 `nixpkgs` 的节点只是其他第三方输入内部的依赖版本，**不是**系统求值用的 nixpkgs。

### 查找实际生效的 nixpkgs 版本

任何需要查阅 nixpkgs 源码（NixOS 模块、包定义、默认值）时，都**必须**先按以下流程确定实际生效的版本，禁止直接假设节点名或使用已知旧版本：

1. 解析 `flake.lock`：读取 `nodes[root].inputs.nixpkgs` 得到节点名，再读取该节点的 `locked` 字段（含 `rev`、`type`、`url`）。
2. 若根输入带 `follows` 链（如某输入 `inputs.nixpkgs.follows = "nixpkgs"`），需顺着映射继续解引用，直到得到 `locked` 非空的节点。
3. 用该 `rev` 直接从 GitHub 拉取源码，例如：`https://raw.githubusercontent.com/NixOS/nixpkgs/<rev>/nixos/modules/...`（tarball 类型输入的短 rev 同样适用于 GitHub raw）。

### Makefile

提供常用构建命令的快捷方式。

### nvfetcher.toml

用于管理一些非 Nixpkgs 包的版本更新。

## 主机配置说明

`hosts/` 目录包含所有主机的配置，每个主机是一个子目录，包含：

| 文件                         | 说明                                      |
| ---------------------------- | ----------------------------------------- |
| `host.nix`                   | 主机元数据（标签、IP、SSH 密钥等）        |
| `configuration.nix`          | 主配置文件                                |
| `hardware-configuration.nix` | 硬件配置（由 nixos-generate-config 生成） |

### 可用标签

| 标签             | 说明                                                       |
| ---------------- | ---------------------------------------------------------- |
| `client`         | 客户端配置（带 GUI）                                       |
| `cn-accel`       | 中国网络加速节点（启用 v2ray、openvpn-gameaccel）  |
| `dn42`           | DN42 节点                                                  |
| `nix-builder`    | Nix 远程构建节点                                           |
| `public-facing`  | 公网可访问节点（用于 Prometheus blackbox 监控等）          |
| `server`         | 服务器配置                                                 |
| `ipv4-only`      | 仅 IPv4                                                    |
| `ipv6-only`      | 仅 IPv6                                                    |
| `lan-access`     | 局域网访问                                                 |
| `cuda`           | NVIDIA CUDA 支持                                           |
| `cuda-pascal`    | Pascal（CC 6.1）CUDA 12 包集（仅编译 CC 6.1）                |
| `low-gpu`        | 低性能 GPU 优化（禁用桌面模糊、简化 mpv 缩放）             |
| `low-ram`        | 低内存优化                                                 |

## 模块系统说明

`nixos/` 目录包含 NixOS 模块，采用分层设计：

### 配置类型

| 文件          | 说明            | 包含的模块                                                                        |
| ------------- | --------------- | --------------------------------------------------------------------------------- |
| `minimal.nix` | 最小化配置      | minimal-apps + minimal-components + minimal-modules + minimal-policies                                                 |
| `server.nix`  | 服务器配置      | minimal-apps + common-apps + server-apps + minimal-components + server-components + minimal-modules + minimal-policies |
| `client.nix`  | 客户端配置      | minimal-apps + common-apps + client-apps + minimal-components + client-components + minimal-modules + minimal-policies |
| `pve.nix`     | Proxmox VE 配置 | minimal-apps + minimal-components + pve-components + minimal-modules + minimal-policies                                       |

### 模块目录

| 目录                  | 说明                                                   |
| --------------------- | ------------------------------------------------------ |
| `minimal-apps/`       | 最小化应用（geoip、nginx-proxy、rsync-server）         |
| `common-apps/`        | 通用应用                                               |
| `server-apps/`        | 服务器应用（coredns、dn42-peerfinder、iperf、bird 等） |
| `client-apps/`        | 客户端应用（firefox、steam、thunderbird、fcitx 等）    |
| `minimal-components/` | 最小化组件（boot、networking、nix、ssh 等）            |
| `minimal-modules/`    | 可上游化模块（独立工作、默认禁用，仅添加 options）     |
| `minimal-policies/`   | 配置策略断言（assertions，检查配置正确性，自动导入到所有角色配置） |
| `server-components/`  | 服务器组件（backup、dn42、logging 等）                 |
| `client-components/`  | 客户端组件                                             |
| `pve-components/`     | Proxmox VE 组件（自动导入到 pve.nix）                  |
| `hardware/`           | 通用硬件配置片段（LVM、QEMU、NVIDIA 等，需在主机配置中手动导入）；`nvidia/cuda-pascal.nix` 是覆盖层，由 flake 模块按主机引用 |
| `optional-apps/`      | 可选应用（部分主机使用，需在主机配置中手动导入）        |
| `optional-cron-jobs/` | 可选定时任务（部分主机使用，需在主机配置中手动导入）    |

### 策略断言说明

`nixos/minimal-policies/` 目录存放配置策略断言（assertions），用于在构建时检查配置是否符合预期约束。该目录会被 `minimal.nix`、`server.nix`、`client.nix`、`pve.nix` 等所有角色配置自动导入。

## 自定义包说明

`pkgs/` 目录包含自定义 Nix 包。每个包目录包含：

- `default.nix` - Nix 构建定义
- `Cargo.toml` / `Cargo.lock` - Rust 依赖配置（适用于 Rust 包）
- `src/` - 源代码
- `build.rs`、`data/`、`assets/` - 构建脚本、编译期内嵌数据与运行时资产（如该包需要）

新增自定义包统一在 `overlays/60-non-flake-packages.nix` 中通过 `final.callPackage ../pkgs/<名> { }` 注册，使用处引用 `pkgs.<名>`。对 Nixpkgs 已有包的修改放在对应 overlay 中。若包带有运行时才读取的资产，约定在 `postInstall` 中安装到 `$out/share/<pname>/`，由服务单元以参数指向该路径。

### Rust 包优化

所有 Rust 包统一使用性能优先的 release 配置：`lto = true`、`codegen-units = 1`；不依赖 panic 展开时使用 `panic = "abort"`，依赖 `catch_unwind` 或展开清理的包必须保留 unwind。符号剥离使用 `strip = "symbols"`（已有的 `strip = true` 也可保留），并在 `buildRustPackage` 中设置 `stripAllList = [ "bin" ];`，不能只依赖 Cargo 的 strip 配置。

所有适用的 Rust 包在 Nix 构建定义中设置 `env.RUSTC_BOOTSTRAP = 1;` 和 `env.RUSTFLAGS = "-Zlocation-detail=none -Zfmt-debug=none";`，省去源码位置和派生 `Debug` 格式化信息。这些不稳定选项依赖当前 Rust 编译器支持，升级后必须重新构建验证；它们会降低 panic 与 `{:?}` 日志的诊断能力，不能假设日志输出保持不变。已有其他 rustflags 时保留并合并，不能覆盖；确实依赖这些诊断信息的包应在对应代码或专属文档中记录例外理由。

逐包检查原生依赖、动态库加载、NSS 和 DNS/TLS 行为，兼容的包必须通过 `final.pkgsStatic.callPackage` 构建静态 musl 包；存在兼容性限制的包保留原工具链，并在对应包的代码或专属文档中记录原因。包统一在 `overlays/60-non-flake-packages.nix` 注册，调用方直接引用 `pkgs.<包名>`，不要在模块中重新 `callPackage`。

**禁止使用 size profile**：release 保留默认的 `opt-level = 3`，不得设置 `opt-level = "s"` 或 `"z"`，也不得通过环境变量或 rustflags 绕过。即使用户要求体积优先，也必须先明确警告可能导致吞吐下降或延迟增加，在对应包的代码注释或专属文档中记录请求理由、性能取舍和验证依据，再取得用户明确确认；确认前不得启用。体积或内存收益必须实测，不能从配置推断。

## 覆盖层说明

`overlays/` 目录包含 Nixpkgs 覆盖层，按数字前缀排序执行。文件命名格式为 `数字前缀-描述.nix`，数字越小越先执行。

`overlays/default.nix` 会自动加载目录下所有非 `default.nix` 的 `.nix` 文件。

## 补丁说明

`patches/` 目录包含各种软件补丁：

- 根目录：通用软件补丁
- `patches/nixpkgs/`：针对 Nixpkgs 的补丁

## Flake 模块说明

`flake-modules/` 目录包含 Flake 输出模块：

| 文件/目录                  | 说明             |
| -------------------------- | ---------------- |
| `nixd.nix`                 | Nixd LSP 配置    |
| `nixos-configurations.nix` | NixOS 配置生成   |
| `nixpkgs-options.nix`      | Nixpkgs 选项配置 |
| `commands/`                | 自定义命令       |

## 其他重要组件

### helpers/ 目录

辅助函数和常量定义：

| 文件/目录          | 说明                                        |
| ------------------ | ------------------------------------------- |
| `default.nix`      | 主入口，导出所有辅助函数                    |
| `constants.nix`    | 常量定义                                    |
| `geo.nix`          | 地理位置数据                                |
| `host-options.nix` | 主机选项定义                                |
| `cities.json`      | 城市数据                                    |
| `constants/`       | 各类常量（端口、网络、区域等）              |
| `fn/`              | 辅助函数（nginx、hosts、systemd 等） |
| `gpg-keys/`        | GPG 公钥导出（二进制，供 WKD 站点与 DNS OPENPGPKEY 记录使用） |

### dns/ 目录

DNS 配置，使用 DNSControl 管理：

| 目录/文件     | 说明         |
| ------------- | ------------ |
| `default.nix` | DNS 配置入口 |
| `core/`       | DNS 核心模块 |
| `domains/`    | 各域名配置   |

支持的 DNS 提供商：

- 注册商：DOH、Porkbun
- DNS 服务商：BIND、Cloudflare、deSEC、Gcore、HE.net

### home/ 目录

Home Manager 仅由客户端角色通过 `nixos/client-components/home-manager.nix` 接入；其他角色不导入 Home Manager。

| 文件               | 说明                     |
| ------------------ | ------------------------ |
| `client.nix`       | 客户端 Home Manager 配置 |
| `common-apps/`     | 通用应用配置             |

## 操作指南

### 新增 Flake 输入

#### 步骤 1：在 flake.nix 中添加输入

在 [`flake.nix`](flake.nix) 的 `inputs` 块中添加新的输入。

**基本输入格式**：

```nix
input-name = {
  url = "github:owner/repo";
};
```

**带 follows 的输入格式**（共享依赖，避免重复下载）：

```nix
input-name = {
  url = "github:owner/repo";
  inputs.nixpkgs.follows = "nixpkgs";
  inputs.systems.follows = "systems";
};
```

**非 Flake 输入格式**：

```nix
input-name = {
  url = "https://example.com/file.tar.gz";
  flake = false;
};
```

#### 步骤 2：使用 Flake 输入

**在 Flake 模块中导入**：

在 [`flake.nix`](flake.nix:182) 的 `imports` 列表中添加：

```nix
inputs.some-flake.flakeModules.someModule
```

**在 NixOS 模块中使用**：

通过 `inputs` 参数访问，例如在 [`helpers/default.nix`](helpers/default.nix) 中 `inputs` 已作为参数传入。

**在 Overlay 中使用**：

在 [`overlays/`](overlays/) 目录下创建新的 overlay 文件，通过 `inputs` 参数访问 flake 输入。

#### 步骤 3：更新 Flake 锁

```bash
nix flake lock --update-input input-name
```

### 添加 NixOS 模块

#### 步骤 1：确定模块类型

根据模块用途选择目录：

| 模块类型   | 目录                        | 自动导入的配置          |
| ---------- | --------------------------- | ----------------------- |
| 最小化应用 | `nixos/minimal-apps/`       | minimal, server, client |
| 通用应用   | `nixos/common-apps/`        | server, client          |
| 服务器应用 | `nixos/server-apps/`        | server                  |
| 客户端应用 | `nixos/client-apps/`        | client                  |
| 最小化组件 | `nixos/minimal-components/` | minimal, server, client |
| 可上游化模块 | `nixos/minimal-modules/`  | minimal, server, client |
| 服务器组件 | `nixos/server-components/`  | server                  |
| 客户端组件 | `nixos/client-components/`  | client                  |

#### 步骤 2：创建模块文件

在对应目录下创建 `.nix` 文件，或创建包含 `default.nix` 的模块子目录。模块会自动被配置类型导入，无需手动注册。

自动导入机制：各配置文件（[`minimal.nix`](nixos/minimal.nix)、[`server.nix`](nixos/server.nix)、[`client.nix`](nixos/client.nix)）使用 `builtins.readDir` 导入对应目录的所有直接子项；目录通过 `default.nix` 导入。辅助脚本、测试及专属文档应放在模块子目录中，不要直接放在这些自动导入目录的根层。

### 添加 Overlay

#### 步骤 1：创建 Overlay 文件

在 [`overlays/`](overlays/) 目录下创建新文件，命名格式为 `数字前缀-描述.nix`。

数字前缀决定执行顺序：

- `00-` 到 `39-`：基础配置
- `40-` 到 `59-`：包覆盖
- `60-` 到 `89-`：非 Flake 包
- `90-` 以上：优化和清理

#### 步骤 2：编写 Overlay

```nix
# overlays/50-my-overlay.nix
final: prev: {
  # 覆盖现有包
  somePackage = prev.somePackage.overrideAttrs (old: {
    # 修改属性
  });

  # 添加新包
  myPackage = final.callPackage ../pkgs/my-package { };
}
```

Overlay 会自动被 [`overlays/default.nix`](overlays/default.nix) 加载。

### 分配服务端口号

#### 端口分配机制

端口常量定义在 [`helpers/constants/ports.nix`](helpers/constants/ports.nix) 中，使用嵌套属性结构组织。

**端口范围规划**：

| 端口范围    | 用途                          |
| ----------- | ----------------------------- |
| 1-9999      | 知名服务和标准端口            |
| 10000-13999 | 自定义服务端口                |
| 30000+      | 特殊用途（如 WireGuard 转发） |

#### 步骤 1：选择合适的端口

1. 查看现有端口分配，避免冲突
2. 根据服务类型选择合适的端口范围
3. 相关服务的端口尽量相邻

#### 步骤 2：添加端口常量

在 [`helpers/constants/ports.nix`](helpers/constants/ports.nix) 的 `port` 属性集中添加：

```nix
port = {
  # ... 现有端口 ...

  # 新服务端口
  MyService = 13xxx;           # 单个端口
  MyService.API = 13xxx;       # 带子服务的端口
  MyService.UI = 13xxx;

  # 端口范围
  MyService.Start = 13xxx;
  MyService.End = 13xxx;
};
```

**端口必须按端口号数值升序排列**。`port` 属性集中的每一行都要按其端口号从小到大排序，新增端口时应插入到数值正确的位置，而非简单追加到末尾。带嵌套属性的端口（如 `MyService.API`）同样按其端口号参与排序。

#### 步骤 3：在模块中使用端口

```nix
{ LT, ... }:
{
  services.myService = {
    port = LT.port.MyService;
  };
}
```

`LT` 辅助对象在模块中自动可用，包含所有常量和辅助函数。

#### 步骤 4：使用字符串格式端口

如果需要字符串格式的端口号，使用 `portStr`：

```nix
portStr.MyService  # 返回 "13xxx" 而非 13xxx
```

## 开发指南

### 提交信息约定

提交标题使用英文，格式为 `<scope>: <summary>`；需要细分范围时使用 `<scope>(<subscope>): <summary>`。

- `scope` 使用小写的模块、应用或目录名；主机配置使用 `hosts(<hostname>)`。
- `summary` 以小写的祈使动词开头，简洁描述改动，不加句号；专有名称保留原有大小写。
- 通用维护使用 `general`，自动更新使用 `auto`，项目文档使用 `docs`；不要无故改用 `feat:`、`fix:` 等类型前缀。
- 提交前查看近期 `git log`，沿用相关范围的命名；不同目的的改动保持独立提交。
- 只有用户明确授权时才改写已有提交；提交、推送和部署分别取得授权。

涉及 `inputs.secrets`（[`flake.nix`](flake.nix)）时另有三条约束：

- 提交内容只有 secrets 仓库的新 revision（`flake.lock` 中 `secrets` 节点变化）时，标题固定为 `general: update secrets`，不加正文，也不换用 `secrets:`、`flake:` 等其它 scope。
- 提交标题不得描述 secrets 仓库内部的改动，包括新增了哪个 secret、文件名和用途；需要说明时只写 config 仓库这一侧的改动。
- secrets 改动与 config 改动落在同一个提交时按目的判断：以 secrets 更新为主就保持固定标题，包含实际行为改动就照常命名；新增 secret 与引用它的模块一起提交时按 config 侧的行为改动正常命名。

示例：`home: replace the launcher`、`hosts(example): enable the serial console`、`docs: document commit message conventions`。

### 常用命令

构建全部 NixOS 主机配置时，使用 `make build`，不要自行拼接逐主机构建命令替代。

```bash
# 构建全部主机配置
make build

# 检查配置
nix flake check

# 构建主机配置
nix build .#nixosConfigurations.<hostname>.config.system.build.toplevel

# 部署到远程主机（使用 Colmena）
nix run .#colmena apply

# 更新 DNS 配置
nix run .#dnscontrol

# 更新 Flake 输入
nix run .#update-flake
```

### 外部应用接入与验收

1. **沿用现有源码管理流程**：先检查 `nvfetcher.toml` 和 `LT.sources` 的用法。更新时使用 `nix run .#nvfetcher -- -f '^<包名>$' --keep-old` 限定目标，检查生成文件的差异，避免顺带更新其他包；不要手工修改生成文件。上游会删除旧 release 的包（下载地址随版本消失）如果自动更新滞后，按包所在仓库自己的更新脚本重新生成版本与哈希，再更新对应 flake 输入；不要在本仓库 overlay 里复制一份 version/hash 覆盖，否则每次上游删除 release 都要再改一遍。
2. **先核实实际接口**：阅读锁定版本的源码，核对启动参数、配置字段和监听方式。外部模型或 API 的标识、请求格式、返回维度及鉴权应通过小请求实测，不凭名称或文档示例推断兼容性。
3. **分别检查密钥与 socket 权限**：使用现有密钥仓库和配置生成机制，不把明文写入 Nix store、日志或验收产物。允许代理连接 Unix socket，不代表允许代理读取同目录的机密配置；应分别验证目录、配置文件与 socket 的实际权限。账户数据库中的组成员不等于长驻进程已持有的附加组，验收时也要检查实际进程的身份与组列表。
4. **先检查部署影响**：检查求值结果、生成的配置与 systemd 单元，再对明确指定的主机执行 Colmena dry-activate。审阅实际停止、重启和重载清单，不把无关服务的变化当作新增模块的必然结果，也不为通过部署而盲修其他模块。
5. **区分各阶段完成状态**：文件复制或恢复应同时校验内容和执行权限，Nix store 路径也受执行位影响；运行验收应检查真实打包进程、服务状态、journal、后端连接和应用接口。数据已复制、服务已启动、首次索引完成是不同状态，未完成的阶段必须明确报告。健康检查成功不代表 API 与 MCP 路由均可用，应经过实际反向代理入口测试初始化、工具发现与查询，并核对 Host、Origin 等转发行为。自编验收脚本应先对照真实响应建立解析预期，不把脚本解析错误直接当成服务故障。
6. **模型权重不进 store，首次下载交给受 guard 约束的一次性单元**：数十 GB 的权重放在主机缓存目录，由 `llama-swap-provision-<model>` oneshot 单元在首次服务前下载，`ConditionPathExistsGlob` 以模型自身的配置文件为完成标记（缺失才运行，目录被清空后自动重新触发）。不要把它塞进模型的 `cmd`：llama-swap 的 `healthCheckTimeout` 只在健康检查报告加载进度时重置，下载阶段不产生进度，会被判为启动失败。下载与首次加载耗时（数十分钟）应与服务启动、请求验证分别记录。
7. **升级后核对解包目录与服务自己计算的源码哈希**：包装器把应用文件解包到缓存目录并与新 store 路径合并，旧版本残留的文件会让应用算出的源码哈希与其自带构建元数据不一致，进而误判需要重新编译。解包代码要镜像（删除源中已不存在的文件）而非只做合并，否则每次升级都会重演。
6. **完成后记录通用经验**：只在本文件补充可复用的开发与验证流程，不记录具体应用的配置细节、密钥、部署 revision 或临时产物路径。提交、推送和部署分别遵守用户的授权范围。

### 添加新主机

1. 在 `hosts/` 目录下创建新目录
2. 创建 `host.nix` 定义主机元数据
3. 创建 `configuration.nix` 导入所需模块
4. 运行 `nixos-generate-config` 生成 `hardware-configuration.nix`

## 代码风格

### 防火墙区域声明

同一模块内的 `lantian.firewall.zones` 声明统一写在一个 `lantian.firewall.zones = { ... };` 属性集中，不要散落多个 `lantian.firewall.zones.<zone>... = ...` 赋值。

端口条目的 `type = "local"` 使用属性路径简写，不要写成 `{ type = "local"; }`：

```nix
lantian.firewall.zones = {
  LTNET.tcpPorts."${LT.portStr.SSH}".type = "local";
};
```

`forward` 和 `reject` 条目仍使用属性集形式。

### 密钥文件引用

需要把 secrets 仓库中的单个文件放进 store 时（`sops.secrets.<name>.sopsFile`、`BindReadOnlyPaths`、服务命令行参数等），统一用 `LT.secret "<相对路径>"`（[`helpers/fn/secret.nix`](helpers/fn/secret.nix)），由 `pkgs.runCommand` 只复制该文件。

禁止把 `inputs.secrets + "/..."` 直接用作派生依赖：该字符串携带整个 secrets 仓库的 store 路径上下文，会让整个仓库进入系统闭包并被推到二进制缓存。仅在求值期读取的 `import (inputs.secrets + "/...")`、`builtins.readFile (...)` 不受影响。

[`nixos/minimal-components/secrets-closure.nix`](nixos/minimal-components/secrets-closure.nix) 把 `inputs.secrets.outPath` 加入 `system.forbiddenDependenciesRegexes` 作为兜底断言；由于 sops 文件在求值期尚不存在，该模块同时关闭 `sops.validateSopsFiles`。

## 架构图

```mermaid
graph TB
    subgraph Flake Inputs
        nixpkgs[nixpkgs]
        home-manager[home-manager]
        agenix[sops-nix]
        colmena[colmena]
        nur-xddxdd[nur-xddxdd]
        others[其他 30+ 输入]
    end

    subgraph Flake Outputs
        flake-modules[flake-modules/]
        helpers[helpers/]
        hosts[hosts/]
        nixos[nixos/]
        overlays[overlays/]
        pkgs[pkgs/]
    end

    subgraph NixOS Configurations
        minimal[minimal.nix]
        server[server.nix]
        client[client.nix]
        pve[pve.nix]
    end

    nixpkgs --> overlays
    overlays --> helpers
    helpers --> hosts
    helpers --> nixos
    flake-modules --> hosts
    hosts --> minimal
    hosts --> server
    hosts --> client
    hosts --> pve
    nixos --> minimal
    nixos --> server
    nixos --> client
    nixos --> pve
```

## 依赖关系

```mermaid
graph LR
    subgraph Core
        flake[flake.nix]
        helpers[helpers/]
    end

    subgraph Modules
        nixos[nixos/]
        home[home/]
        dns[dns/]
    end

    subgraph Customizations
        overlays[overlays/]
        patches[patches/]
        pkgs[pkgs/]
    end

    subgraph Hosts
        hosts[hosts/]
    end

    flake --> helpers
    flake --> nixos
    flake --> home
    flake --> dns
    flake --> overlays
    flake --> pkgs
    flake --> hosts

    helpers --> nixos
    helpers --> hosts
    helpers --> dns

    overlays --> patches
    nixos --> home
    hosts --> nixos
```
