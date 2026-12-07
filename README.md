<p align="center">
  <img src="docs/screenshots/app-icon.png" width="96" alt="Tarkh 应用图标" />
</p>

<h1 align="center">Tarkh — 私密的设备端移动 AI 与 USB-C 计算引擎</h1>

<p align="center">
  <a href="https://huggingface.co/RTorney/Qwen4-35B-A3B-Tarkh-Mobile-GGUF"><img src="https://img.shields.io/badge/%F0%9F%A4%97%20Hugging%20Face-Qwen4--35B--A3B--Mobile-F59E0B?style=for-the-badge" alt="Qwen4-35B-A3B 移动模型"/></a>
  <a href="https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile"><img src="https://img.shields.io/badge/%F0%9F%A4%97%20Hugging%20Face-Inkling--2--Mini--Mobile-FFD21E?style=for-the-badge" alt="Inkling-2-Mini 移动模型"/></a>
  <a href="https://github.com/RubenTorney/tarkh/releases/latest"><img src="https://img.shields.io/badge/Android%20APK-v1.1.0%20ARM64-10B981?style=for-the-badge&logo=android&logoColor=white" alt="下载 Android APK"/></a>
  <a href="docs/USB-COMPUTE-SERVER.md"><img src="https://img.shields.io/badge/USB--C%20Server-VS%20Code%20%2B%20OpenCode-06B6D4?style=for-the-badge" alt="USB 计算服务器"/></a>
</p>

**Tarkh** 包含自给自足的移动大模型运行时（`quanta_core/`，`1.7 MiB`、零依赖 C++20 ARM64 二进制文件）和离线优先的 Android 工作空间（`quanta_app/`）。上游在 12 GB 手机上直接运行 **Qwen4-35B-A3B**，报告预填充 `57.99 tok/s`、实时 HTTP + DFlash2 `28.84 tok/s`、Suffix Wide-32 `30.69 tok/s`、冷加载 `0.06s`、交换空间占用 `0`；**Inkling-2-Mini** 达到 `25.5 tok/s`，支持 **128k 上下文**。另有**一键 USB-C 计算服务器模式**，让手机为 VS Code、OpenCode 或 Claude Code 提供本地推理，无需云端调用。

本分支新增**简体中文**，新安装默认中文，可在设置中切换英文或法文。下列性能数据、截图和视频均来自上游，未因汉化重新测量；图片中的原版界面文字予以保留。

<p align="center">
  <img src="docs/screenshots/qwen4-wave9-x-showcase.png" width="100%" alt="Tarkh v1.1 Wave 9 — Galaxy S24 Ultra（12 GB）运行 Qwen4-35B-A3B" />
</p>

---

## 🔥 v1.1.0 新特性 — Qwen4-35B-A3B Wave 9 移动引擎

在 12 GB Android 手机上原生运行 [**`RTorney/Qwen4-35B-A3B-Tarkh-Mobile-GGUF`**](https://huggingface.co/RTorney/Qwen4-35B-A3B-Tarkh-Mobile-GGUF)（**35B 混合 MoE + 门控 DeltaNet + Flash PLE**），**不使用交换空间**，**冷启动 `0.06–0.16s`**：

### `1.0×` 实时录屏（未经剪辑，Galaxy S24 Ultra）

<table>
  <tr>
    <td align="center" width="68%">
      <a href="docs/screenshots/qwen4-opencode-live-1x.mp4"><img src="docs/screenshots/qwen4-opencode-live-preview.png" width="100%" alt="Qwen4-35B-A3B 通过 USB-C 在 OpenCode 实时运行（1.0 倍速）" /></a><br/>
      <sub><b>通过 USB-C 使用 OpenCode v2.0.27（1.0× 实时）</b> — 平均 <code>18.3 tok/s</code>（DFlash2 瞬时 <code>35.7 tok/s</code>，接受率 <code>73.4%</code>，启动 <code>0.16s</code>，交换空间 <code>0</code>）· <a href="docs/screenshots/qwen4-opencode-live-1x.mp4">观看 MP4</a></sub>
    </td>
    <td align="center" width="32%">
      <a href="docs/screenshots/qwen4-light-app-live-1x.mp4"><img src="docs/screenshots/07-qwen4-light-mode.png" width="100%" alt="Tarkh 冰霜浅色模式实时演示（1.0 倍速）" /></a><br/>
      <sub><b>Tarkh 浅色模式应用（1.0× 实时）</b> — 实时 <code>20.9 tok/s</code>，预填充 <code>1.1s</code>，交换空间 <code>0</code> · <a href="docs/screenshots/qwen4-light-app-live-1x.mp4">观看 MP4</a></sub>
    </td>
  </tr>
</table>

| 指标（`Qwen4-35B-A3B-96E-Turbo-Q4Core-Q2-PV`，活跃部分 `4.74 GiB` + Flash PLE `5.36 GiB`）| Wave 7 | **Wave 9（`v1.1.0`）** | 变化 |
|---|---:|---:|---:|
| **冷加载 (`10.10 GiB` GGUF + `212 MiB` DFlash2)** | `1.48 s` | **`0.06–0.16 s`** (`0.00 s` DF2) | **9×–24× 加速** |
| **预填充 (`pp256`, L1D 分块 ARMv8.6 `i8mm SMMLA`)** | `41.47 tok/s` | **`57.99 tok/s`** | **`+39.8%`** |
| **实时 OpenAI HTTP 服务 (`+ 预打包 DFlash2`)** | `14.27 tok/s` | **`28.84 tok/s`** | **`2.02×` 加速** |
| **零额外 RAM 推测解码峰值 (`SuffixDrafterV5` Wide-32)** | `26.11 tok/s` *(1.12G MTP)* | **`30.69 tok/s`** *(0 MiB 草稿)* | **`+17.5%`, `100%` 逐位一致** |
| **普通 `B=1` 解码 (`FP16` DeltaNet + `K8V4` + `Hot-64K`)** | `18.36–20.06 tok/s` | **`21.30 tok/s`** | **`+6.2%–16.0%`** |
| **进程堆 (`RssAnon`) / 交换空间 (`Vm交换空间`)** | `~1,130 MiB` / `0` | **`82.5–175 MiB`** / **`0 MiB`** | **`-949 MiB` (`-85%`)** |

<details>
<summary><b>S24 Ultra 详细速度与 Wave 9 架构图</b></summary>

![Tarkh v1.1 Wave 9 Qwen4-35B-A3B S24 Ultra Benchmarks](reports/qwen4_mobile_s24ultra_speed.svg)

![Tarkh Wave 9 Architecture & RAM Savings](reports/qwen4_wave9_architecture_kpi.svg)

</details>

### Wave 9 主要工程改进（`v1.1.0`）
- **零额外 RAM 的 `Q4PACK4R` 预打包（`--repack-q4-inplace`）**：对 Qwen4 GGUF（384 个张量）和 `qwen4-dflash2-q4.pack`（`212 MiB`）使用可逆的原位 `TileQ4_0_4r` 磁盘布局。通过只读 `mmap` 挂载（`--no-pack-dense`），减少约 `949 MiB` 堆副本，启动耗时 `0.06–0.16 s`。
- **原生 ARM64 `i8mm` 预打包 DFlash2 草稿器 + `SuffixDrafterV5` Wide-24/32**：`212 MiB` 的并行 7 词元草稿器（`10.8 ms/rd`、接受率 `79–93%`、加载 `0.00 s`）级联在带 ChatML 边界保护的 `O(1)` 哈希后缀匹配器之后，**与贪心解码（`T=0`）逐位完全一致**，可直接在 Tarkh Android 应用中导入 `.pack`！
- **L1D 分块、单次权重流式读取（`prfm pldl1keep`）**：重排 `quanta_core/batch_kernels.hpp` 中全部 7 个批量 GEMM 内核，实现 4 行 L1D 复用，使 `pp256` 预填充达到 **`57.99 tok/s`**。
- **ARMv8.2 `FP16` DeltaNet + `K8V4` KV + 一次性 PLE 驱逐 + 两阶段 `Hot-64K` 语言模型输出头**：循环状态减半（`60 → 30 MiB`）；加载/重置时驱逐一次性 `pread()` PLE 页，减少 `242 MiB` 陈旧缓存，避免逐词元停顿；回收 `200 MiB` 冷词表尾部，同时保留全部代码及拉丁/欧洲语言词元的保真度。

---

## ⚡ Inkling-2-Mini 移动模型系列（最快 → 最高质量）

所有模型均位于 [**`RTorney/Inkling-2-Mini-Tarkh-Mobile`**](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile)，下表按**手机端最快到桌面/16 GB 设备最高质量**排序：

| 档位（最快 → 最慢）| 模型文件（点击下载）| 大小 | S24 Ultra 解码 | Top-1 ↑ | KLD ↓ | 适用场景 |
|---|---|---:|---:|---:|---:|---|
| ![#1 Fastest](https://img.shields.io/badge/%F0%9F%9F%A2_FASTEST-25.5_tok%2Fs-00C853?style=flat-square) | [**`REAP-80E-K4.gguf`**](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/Inkling-2-Mini-Tarkh-REAP-80E-K4.gguf) *(+ [`reap80e Hot-16k`](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/tarkh-hot16k-inkling2-reap80e.q4_0.bin))* | **4.27 GiB** | **25.48 tok/s** *(majflt=0)* | 82.75% | 0.3051 | **8–12 GB 手机入门首选** — 体积最小、速度最快 (`-41%` 相对 Unsloth 的大小) |
| ![Fast 128E](https://img.shields.io/badge/%F0%9F%94%B5_FAST_128E-23.7_tok%2Fs-00B0FF?style=flat-square) | [**`128E-K4-Apex.gguf`**](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/Inkling-2-Mini-Tarkh-128E-K4-Apex.gguf) *(+ [`128E Hot-16k`](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/tarkh-hot16k-inkling2.q4_0.bin))* | **6.43 GiB** | **23.65 tok/s** *(majflt=0)* | 85.85% | 0.1964 | **12 GB 旗舰手机** — 最快的完整 128 专家模型 |
| ![Best Balance](https://img.shields.io/badge/%F0%9F%94%B7_BEST_BALANCE-22.7_tok%2Fs-2979FF?style=flat-square) | [**`Apex-Speed-K6.gguf`**](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/Inkling-2-Mini-Tarkh-Apex-Speed-K6.gguf) *(+ [`128E Hot-16k`](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/tarkh-hot16k-inkling2.q4_0.bin))* | **6.39 GiB** | **22.65 tok/s** *(majflt=0)* | **87.41%** | **0.1537** | **推荐日常使用（12 GB 手机）** — 速度与质量最均衡 |
| ![Compact](https://img.shields.io/badge/%F0%9F%9F%A1_COMPACT_128E-19.7_tok%2Fs-F59E0B?style=flat-square) | [**`128E-K4-Pocket.gguf`**](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/Inkling-2-Mini-Tarkh-128E-K4-Pocket.gguf) / [**`Pocket-K6.gguf`**](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/Inkling-2-Mini-Tarkh-Pocket-K6.gguf) | **5.60 GiB** | **19.70 tok/s** *(majflt=0)* | 83.78% / 85.13% | 0.2520 / 0.2089 | **8–12 GB 手机及 Pi 5（8 GB）** — 更多可用内存余量 |
| ![Quality 12GB](https://img.shields.io/badge/%F0%9F%9F%A3_QUALITY_%3C6.5GB-9.6_tok%2Fs-8B5CF6?style=flat-square) | [**`Prism-K6.gguf`**](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/Inkling-2-Mini-Tarkh-Prism-K6.gguf) | **6.47 GiB** | 9.63 tok/s @ 2k | **88.47%** | **0.1287** | **12–16 GB 质量优先** — 12 GB 内存门槛内的最佳精度 |
| ![Max Quality](https://img.shields.io/badge/%F0%9F%9F%A0_MAX_QUALITY-16GB%2B_%2F_Pi_5-F97316?style=flat-square) | [**`Prism-Max-K6.gguf`**](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/Inkling-2-Mini-Tarkh-Prism-Max-K6.gguf) | **7.26 GiB** | *仅限 16 GB 以上* | **89.62%** *(90.54% @ K=8)* | **0.0981** *(0.0809 @ K=8)* | **16 GB 手机、树莓派 5（16 GB）、桌面** — Tarkh 最高质量 |
| ![AllQ2 16GB](https://img.shields.io/badge/%F0%9F%9F%A4_ALL--Q2_NEON-16GB%2B_%2F_Pi_5-64748B?style=flat-square) | [**`AllQ2-K6.gguf`**](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/Inkling-2-Mini-Tarkh-AllQ2-K6.gguf) / [**`128E-K4-AllQ2.gguf`**](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/Inkling-2-Mini-Tarkh-128E-K4-AllQ2.gguf) | **7.25 GiB** | *12 GB 上 7.95 t/s（分页）* | 88.50% / 86.42% | 0.1232 / 0.1745 | **16 GB 手机及 Pi 5（16 GB）** — 100% NEON `Q2_0`, 不使用 `IQ1` |
| ![Reference](https://img.shields.io/badge/%E2%9A%AA_UNSLOTH_REF-Desktop_%2F_16GB%2B-475569?style=flat-square) | *Unsloth `UD-IQ1_S` (外部参考)* | *7.23 GiB* | *12 GB 上 OOM / LMK（预填充 4.50）* | *91.44% (@ K=8)* | *0.0675 (@ K=8)* | *仅限桌面 / GPU / 16 GB 以上（超过 12 GB Android 内存门槛）* |

> **选型建议：** 8–12 GB 手机追求**最快速度（`25.5 tok/s`）**可选 **`🟢 REAP-80E-K4`**（`4.27 GiB`）；12 GB 旗舰追求**日常质量与速度平衡（`22.7 tok/s`）**可选 **`🔷 Apex-Speed-K6`**（`6.39 GiB`）。配合仅 `27 MiB` 的 **`Hot-16k`** 文件，可减少 `228 MiB` RAM 并使词表投影加速 `3×–5.5×`。

---

## 🚀 在 Android 上安装与运行（60 秒）

1. **安装 Android ARM64 APK**
   - 从 [**GitHub Releases**](https://github.com/RubenTorney/tarkh/releases/latest) 下载上游 `tarkh-v1.1.0-android-arm64.apk` 并安装；需要本分支的中文界面时，请按下方步骤从汉化源码构建。
2. **从 Hugging Face 下载模型**
   - **旗舰 35B MoE（`Qwen4-35B-A3B`）**：下载 [**`Qwen4-35B-A3B-Tarkh-Mobile-96E-Turbo-Q4Core-Q2-PV.gguf`**](https://huggingface.co/RTorney/Qwen4-35B-A3B-Tarkh-Mobile-GGUF/resolve/main/Qwen4-35B-A3B-Tarkh-Mobile-96E-Turbo-Q4Core-Q2-PV.gguf)（活跃 RAM `4.74 GiB` + Flash PLE `5.36 GiB`），可另选预打包 [**`qwen4-dflash2-q4.pack`**](https://huggingface.co/RTorney/Qwen4-35B-A3B-Tarkh-Mobile-GGUF/resolve/main/qwen4-dflash2-q4.pack)（`212 MiB`，HTTP 加速 `2.02×`，可在 Tarkh 直接导入 `.pack`）。
   - **小巧高速（`Inkling-2-Mini`，`128k` 上下文）**：下载 [**`Inkling-2-Mini-Tarkh-REAP-80E-K4.gguf`**](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/Inkling-2-Mini-Tarkh-REAP-80E-K4.gguf)（`4.27 GiB`，`25.5 tok/s`），可另选 [`tarkh-hot16k-inkling2-reap80e.q4_0.bin`](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile/resolve/main/tarkh-hot16k-inkling2-reap80e.q4_0.bin)（`27 MiB`）。
3. **启动与自动校准**
   - 打开 **Tarkh → 模型与引擎**，选择 `.gguf`，点击 **设备自动校准**，自动检测高性能 CPU 核心和 Vulkan GPU，然后**完全离线**聊天。

---

## 🔌 将手机用作 USB-C 计算服务器（30 秒）

通过 USB-C 连接手机，将其作为 **VS Code + OpenCode**、**Claude Code**、**Continue.dev** 或 **Aider** 的私密本地大模型服务器：

```bash
# 1. 手机：打开 Tarkh → 模型与引擎 → USB 服务器，记下手机端口
# 2. 电脑：用一条命令建立 USB-C 隧道
./bin/tarkh-usb-connect.sh <phone_port>

# 3. 在 VS Code / 终端中使用 OpenCode 轻量手机智能体聊天
opencode --agent phone
```

- **完整配置（`opencode.json`、Claude Code LiteLLM 桥接、访问边界与断开连接）**：[`docs/USB-COMPUTE-SERVER.md`](docs/USB-COMPUTE-SERVER.md)

---

## Tarkh 界面预览

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/07-qwen4-light-mode.png" width="195" alt="Qwen4-35B-A3B 实时浅色模式" /><br/><sub><b>Qwen4-35B-A3B 实时运行（冰霜浅色）</b></sub></td>
    <td align="center"><img src="docs/screenshots/01-chat-dark-code.png" width="195" alt="黑曜石深色模式与代码" /><br/><sub><b>黑曜石深色与代码卡片</b></sub></td>
    <td align="center"><img src="docs/screenshots/02-chat-light-mode.png" width="195" alt="一键冰霜浅色模式" /><br/><sub><b>一键浅色模式</b></sub></td>
    <td align="center"><img src="docs/screenshots/03-web-search-sources.png" width="195" alt="内置联网搜索" /><br/><sub><b>免密钥联网搜索</b> (<a href="docs/screenshots/tarkh-web-search-demo.mp4">MP4</a>)</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/04-engine-calibration-128k.png" width="195" alt="设备自动校准" /><br/><sub><b>自动校准与 RAM 状态</b></sub></td>
    <td align="center"><img src="docs/screenshots/05-offline-export-pdf-pptx.png" width="195" alt="离线 PDF/PPTX 导出" /><br/><sub><b>完全离线导出 PDF / PPTX / MD</b></sub></td>
    <td align="center" colspan="2"><img src="docs/screenshots/06-prefill-decode-benchmark.png" width="195" alt="应用内预填充与解码基准" /><br/><sub><b>应用内实时预填充与解码基准</b></sub></td>
  </tr>
</table>

---

## 质量与速度基准（Tarkh 对比 Unsloth）

所有模型使用**完全相同的 100 个盲测片段 KL 散度评估流程**，与官方 `BF16/NVFP4` 参考权重比较，同时测试 Unsloth 最小公开量化模型（`unsloth/Inkling-2-Mini-GGUF :: Inkling-2-Mini-UD-IQ1_S.gguf`，`7.231 GiB`）。

![KL 散度与 GGUF 文件大小](reports/pareto-kld-vs-size.svg)

![Top-1 词元一致率与 GGUF 文件大小](reports/pareto-top1-vs-size.svg)

![Samsung Galaxy S24 Ultra 上的质量与实际解码速度](reports/pareto-quality-vs-speed-s24.svg)

![骁龙 8 Gen 3 每词元延迟分解](reports/latency-breakdown-s24.svg)

> **性能定位 — Tarkh 与 Unsloth `UD-IQ1_S`（`7.23 GiB`）**：
> - **Unsloth 的优势**：在桌面/GPU 上的困惑度和 KLD 更优（`K=8` 时 KLD `0.0675`，`K=6` 时 `0.0836`），得益于 8,238 片段 imatrix、`K=8` 活跃专家（每词元 MoE 读取增加 `33%–100%`）、`Q8_0` 注意力及 14 种异构格点量化类型（`IQ2_XXS/XS/S`、`IQ1_S`、`IQ4_XS`、`NVFP4`）。
> - **Tarkh 的优势**：面向 **8–12 GB 实际手机**和 **ARM64 带宽效率**。Unsloth 最小量化（`7.23 GiB`）超过 12 GB Android 的常驻内存门槛（约 `6.5 GiB`），在 ARM64 `llama.cpp` 上预填充仅 `4.50 tok/s`（比 Tarkh 慢 `4×–6×`），并在 12 GB S24 Ultra 解码时触发 LMK / OOM。Tarkh 的 `< 6.5 GiB` 系列（`REAP-80E-K4`、`Apex-Speed-K6`、`128E-K4-Apex`、`Prism-K6`）可全部常驻 RAM（`majflt = 0`），解码 `22.65–25.48 tok/s`、预填充 `19.2–27.8 tok/s`。面向 16 GB 设备及树莓派 5 的 `Prism-Max`（`7.26 GiB`）在 `K=8` 时 KLD 达到 `0.0809`、Top-1 达到 `90.54%`。

---

## 上下文扩展（Samsung Galaxy S24 Ultra，`2k → 128k`）

![Samsung Galaxy S24 Ultra 上从 2k 到 128k 的上下文扩展](reports/context-scaling-s24-ultra.svg)

| 模式 | 短上下文解码（`Hot-16k`）| `64k` 实时 | `128k`（`131,072`）实时 | `128k` 注意力 | 预填充（`128 / 256 / 512` 词元）| 可用 RAM（`128k`）|
|---|---:|---:|---:|---:|---:|---:|
| **`REAP-80E-K4` (`4.27 GiB`) — Turbo (`128k`)** | **25.48 tok/s** | **11.69 tok/s** | **10.73 tok/s** | **24.9 ms (-88.7%)** | **27.23 / 22.30 / 20.56 tok/s** *(majflt=0)* | **5.76 GiB** |
| **`REAP-80E-K4` (`4.27 GiB`) — 精确稠密** | **25.48 tok/s** | 5.66 tok/s *(234 majflt)* | 2.93 tok/s | 219.4 ms | **27.23 / 22.30 / 20.56 tok/s** *(majflt=0)* | **5.80 GiB** |
| **`Apex-Speed-K6` (`6.39 GiB`) — Turbo (`128k`)** | **22.65 tok/s** | **11.91 tok/s** | **10.65 tok/s** | **17.9–18.0 ms** | **18.06–24.92 tok/s** | **5.2–5.6 GiB** |
| **`Apex-Speed-K6` (`6.39 GiB`) — 精确稠密** | **22.65 tok/s** | 6.36 tok/s *（预热）* | 3.68 tok/s *（预热）* | 151.7–221.8 ms | 18.06 / 16.27 / 14.99 tok/s | **4.8–5.5 GiB** |

完整基准、温度数据（`31.9°C → 34.5°C`、约 `5.7 W`）及复现命令见 [reports/CONTEXT-SCALING-128K.md](reports/CONTEXT-SCALING-128K.md)。

---

## 透明、可复现的评估流程

1. **质量与保真度（100 片段盲测 KLD、Top-1 匹配、RMS Δp）**
   - 以官方 `Inkling-2-Mini` `BF16/NVFP4` 权重为基线，使用 `corpus-eval.txt` 的 `100 × 1,024 = 102,400` 个词元：
     ```bash
     llama-perplexity -m <model.gguf> -f corpus-eval.txt \
       --kl-divergence --kl-divergence-base base-bf16nvfp4-c1024-100ch.bin \
       --chunks 100 -c 1024 -ngl 99 -fa on
     ```
   - 跨 `K` 对齐使用 `--override-kv inkling2.expert_used_count=int:<K>`，不修改权重。
   - Unsloth GGUF 使用合并前的 `inkling2_loop` 模式；测试 `llama-perplexity` 与 Android `llama.cpp` 前，将元数据/张量名头部逐位等价地改写为 `inkling2`，没有修改权重字节。

2. **手机速度与 RAM 分析（Samsung Galaxy S24 Ultra，原厂 Android，12 GB LPDDR5X）**
   - 每个模型测试前停止后台推理进程，执行 `am kill-all` 和 `pm trim-caches 4G`，等待 2 秒，记录 `/proc/meminfo`（`MemAvailable = 5.2–6.4 GiB`）。
   - 报告第二次预热稳定运行的 `majflt = 0` 数据：`--threads 6`，绑定 Cortex-X4 + A720 `[7,2,3,4,5,6]`，`--ctx 4096`，`--hot-head ... --hot-head-tau 1.5`。超过约 `6.5 GiB` 常驻门槛的模型如实报告缺页（`7.95 tok/s`、`162,954 majflt`）或 LMK OOM（Unsloth，Android aarch64 `llama-server` 构建 `12572`，预填充 `4.50 tok/s`）。

---

## 主要功能与平台支持

- **简洁的 Apple / ChatGPT 风格界面**：黑曜石深色、冰霜浅色主题，一键日/月切换，可折叠推理过程与清晰代码卡片。
- **完全离线的私密工作空间**：本机添加 **PDF、DOCX、PPTX、图像、CSV、Markdown 和源代码**，将回复导出为 **A4 PDF、16:9 PPTX、Markdown 或源代码**。
- **可选的免 API 密钥联网搜索**：一键 **联网** 开关，带可折叠的引用来源卡片（`[1]`、`[2]` 等）。
- **USB-C 计算服务器**：通过 USB-C 为 OpenCode、Claude Code、Continue.dev、Aider 提供推理，参见 [使用指南](docs/USB-COMPUTE-SERVER.md)。
- **跨平台 ARM64**：**Android ARM64**、原生 **树莓派 5 / Linux ARM64**（[指南](docs/RASPBERRY-PI.md)）及实验性 **iOS**（[指南](docs/IOS-EXPERIMENTAL.md)）。

---

## 从源码构建与测试

```bash
# 1. 构建 Android ARM64 引擎（Android NDK 28）
./bin/build-quanta-core.sh

# 2. 运行主机 C++ 单元测试
g++ -std=c++20 -O3 -Iquanta_core quanta_core/test_kernels.cpp -o /tmp/test_kernels -lpthread -ldl && /tmp/test_kernels

# 3. 运行 Flutter 和 Node 测试
cd quanta_app && flutter analyze && flutter test && cd .. && npm test

# 4. 构建 Android ARM64 发布版 APK
cd quanta_app && flutter build apk --release --target-platform android-arm64
```
