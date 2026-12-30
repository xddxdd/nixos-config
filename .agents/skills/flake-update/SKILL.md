---
name: flake-update
description: 更新本仓库的 flake inputs 与 nvfetcher 包源，然后用 colmena 构建全部主机并逐项修复上游回归时使用。覆盖更新前后的核对、上游修复优先、补丁与覆盖层放置位置、失败定位与验收汇报。
---

# Flake 与包源更新流程

## 适用范围

更新 `flake.lock`（全部 inputs）、`helpers/_sources/generated.nix`（nvfetcher），并让 `make build` 重新全绿。不涉及功能改造；功能改动与锁更新分开提交。

## 触发方式

用户调用本 skill 但没有给出具体命令或目标时（例如只说“更新 flake”，或只附带 skill 而无参数），不要追问确认，直接执行完整更新流程：备份 → 更新全部 inputs 与 nvfetcher 包源（`nix run .#update-flake`，等价于 `nix flake update` + 全量 `nvfetcher` + 各目录 `update.*` 脚本）→ `make build` 并逐项修到全绿。

用户明确指定了包名、input 或子命令时，只执行指定的那一步或那一个目标。

## 流程

1. 备份当前状态：把 `flake.lock` 和 `helpers/_sources/generated.nix` 复制到 `~/.cache/ai-agent/flake-update/`，便于放弃整次更新。
2. 全量更新跑 `nix run .#update-flake`；只更新指定 nvfetcher 包时跑 `nix run .#nvfetcher -- -f '^<包名>$' --keep-old`。
3. 核对 nvfetcher 差异：对每个变化的上游文件用 `nix store prefetch-file` 与 `curl` 得到的实际内容对比哈希。哈希不一致的“更新”是上游缓存抖动，回退生成文件，不要接受。
4. `make build`（colmena 全机队）。失败时按失败 drv 逐个定位：`nix log <drv>` 看本机保存的日志；日志被截断时去构建机的 `/nix/var/log/nix/drvs/<xx>/`，或者对该 drv 单跑 `nix build -L <drv>` 拿到完整输出。
5. 构建前先查重活是什么拉进来的：`nix why-depends --derivation <toplevel.drvPath> <某大包.drvPath>`。常见拉入者：qtwebengine ← fcitx5-chinese-addons / freecad / calibre / zapzap / materialgram（pyside6）；electron ← z-library-desktop / sable-next。再用 `curl -fsSI https://cache.nixos.org/<hash>.narinfo` 确认缓存有没有；同时把自己的 drv 与 `import nixpkgs {}` 的 raw drv 对比，找出是自己 overlay 改了哈希导致无法替换。
6. 修法优先级，从高到低：
   - 上游 nixpkgs 已有修复 PR：取 `https://github.com/NixOS/nixpkgs/pull/<PR>.diff` 存成 `patches/nixpkgs/<PR>.patch`，`git add`，删除本地手写版本。
   - nixpkgs 里已经有需要的属性（例如 `nettle_3`）：直接 `final.<attr>` 复用，不要自己重写 version + hash。
   - 上游没有修复：在 `overlays/` 写最小覆盖，注释里写清失败现象与依据。
6. 需要换内核或驱动版本才能构建的包，优先主机级 pin（如 `lantian.kernel = lib.mkForce pkgs.linux_7_3;`），不要为此锁定整个 flake input。
7. 重新构建前确认没有残留构建：`pkill -f '[c]olmena build'`、`pkill -f '[n]ix-store --no-gc-warning'`，再重启 `make build`。同一时间只允许一个构建或 switch。
8. 大包重编要一次到底：单次 `make build` 可能几小时；每次修完重跑前先核对 drv 改动是否真的会改变 drv 哈希（`nix eval ... drvPath`）。

## 硬性规则

- 新补丁必须 `git add`。flake 只看到 git 跟踪的文件，未跟踪的 `patches/nixpkgs/*.patch` 不参与求值。
- 补丁失败（上游函数搬家/改签名）时，在新源码里找对应实现，用 `diff -u` 按新路径重生成，去掉时间戳并加 `diff --git` 头；不要只改行号猜测。
- 不手写哈希覆盖。能用现有属性就不自己定义 derivation；确实要固定版本时，先搜 nixpkgs 里是否已有该版本属性。
- 不要覆盖会被广泛依赖的底层包（如 `mercurial`、`openssh`）。`mercurial` 是 `pdm-backend` 的依赖，改它会让 pip、pipewire、ffmpeg、qtwebengine、chromium、electron 全部换哈希；只覆盖需要的变体（如 `mercurialFull`）。
- 改完 overlay 后用 raw nixpkgs 对比 drvPath（`ours.<pkg>.drvPath == raw.<pkg>.drvPath`），确认没有波及无关包。
- 不弱化测试。只有确认测试本身在该环境坏掉（sandbox DBus、上游期望未更新）才设 `doCheck = false`，并在注释里写明失败的测试名。
- 包级修复放到 `overlays/50-general.nix`（不是调用它的模块里）；属于 scoped 包集（`qt6Packages` / `kdePackages`）的用 `qt6Packages.overrideScope` 覆盖一次（`kdePackages` 会从 `qt6Packages` 继承，别重复覆盖导致参数重复）。
- 补丁放在拥有该包定义的仓库。私密包（`inputs.secrets`）里的包补丁改在 nixos-secrets 仓库，不要在 nixos-config 里覆盖；改完提交、推送，再 `nix flake update secrets`。
- 模块级修复放对应模块，不要堆在 `flake-modules/`。模块选项只在该模块被导入时才存在，所以不要在不总会导入它的文件里定义它的 option（否则所有主机报 `option ... does not exist`）。
- overlay 走全局列表（`flake-modules/nixpkgs-options.nix` 的 `overlays`），不要用 `pkgs.extend` 造第二个 pkgs 实例。
- 用户说临时禁用某个应用时：注释掉 `home/client-apps/packages.nix` 和 `autostart.nix` 的相关行并写清楚原因，不要删除；用户要求恢复时再解开注释。
- 不改 nvfetcher 生成文件的内容，生成器重跑即可。
- flake.lock 更新单独提交，不与功能改动混在一起；上游输入坏了就回退那一个 input，不要连功能改动一起撤。
- nixos-secrets 的 git hook 已失效（指向被 GC 的 pre-commit）：提交和推送用 `git -c core.hooksPath=/dev/null`；远端有 auto 提交时 `git rebase --autostash` 后普通推送，不 force push。

## 常见大包坑

- `onnxruntime` CUDA（pve-epyc）：
  - CUDA 13.5 的 ptxas 拒绝 sm_107 的 `cvt.e2m1x2.f32`，用 `lib.cmakeFeature "CMAKE_CUDA_ARCHITECTURES"` 去掉 107。
  - 1.32 的 `qmoe_offload.cc` 是 C++ 文件且无条件 `#include <nvtx3/nvToolsExt.h>`，nvtx 头在 `cudaPackages.nvtx.include` 的独立输出里；用 `NIX_CFLAGS_COMPILE += " -I${nvtx.include}/include"`（`CMAKE_CUDA_FLAGS` 对 .cc 无效）。
  - nixpkgs 的 `postFixup` 用 `remove-references-to` 和 `patchelf` 却没放进 `nativeBuildInputs`，需要补上 `final.removeReferencesTo`、`final.patchelf`。
- `cliproxyapi`（llm-agents）：`applyModelPrefixes` 从 `sdk/cliproxy/service_models.go` 搬到了 `sdk/cliproxy/modelcatalog/publication/routes.go`，补丁路径要跟着改。


## 验收与汇报

- `make build` 输出 22/22 `Succeeded`、`All done!`、0 条 `error`。
- 汇报里给出：更新后的关键 input rev（nixpkgs、nur-xddxdd、kernel 等）；每个修复的证据（失败 drv、日志行、PR 编号）；哪些修复没有上游 PR 而留在本地覆盖层；任何仍然未验证的部分。
- 已知长期例外要写清楚，例如需要老驱动的主机继续 pin 旧内核。
