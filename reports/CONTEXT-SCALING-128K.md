# 基准测试、Unsloth 对比、上下文扩展（`2k → 128k`）与温度监测 — Samsung Galaxy S24 Ultra

![KL 散度与 GGUF 文件大小](pareto-kld-vs-size.svg)

![Top-1 词元一致率与 GGUF 文件大小](pareto-top1-vs-size.svg)

![Samsung Galaxy S24 Ultra 上的质量与实际解码速度](pareto-quality-vs-speed-s24.svg)

![骁龙 8 Gen 3 每词元延迟分解](latency-breakdown-s24.svg)

![Samsung Galaxy S24 Ultra 上从 2k 到 128k 的上下文扩展](context-scaling-s24-ultra.svg)

## 概述

以下数据均由上游在原厂 **Samsung Galaxy S24 Ultra**（骁龙 8 Gen 3、12 GB LPDDR5X、UFS 4.0、5,000 mAh 电池）上采集，使用自定义 **`Inkling-2-Mini-Tarkh`** 模型（[Hugging Face](https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile)）及 Tarkh ARM64/Vulkan 引擎（`quanta_core`），与 Unsloth 最小公开量化模型（`unsloth/Inkling-2-Mini-GGUF :: Inkling-2-Mini-UD-IQ1_S.gguf`，`7.231 GiB`）进行同条件比较。汉化版未重新运行这些硬件性能测试。

---

## 1. 透明评估与复现流程

### A. 100 片段盲测质量评估（KLD、Top-1 匹配、RMS Δp）
- **硬件**：双 NVIDIA RTX 3090（`-ngl 99 -fa on`）。
- **基线 logits**：官方 `Inkling-2-Mini` `BF16/NVFP4` 检查点（`base-bf16nvfp4-c1024-100ch.bin`）。
- **评估集**：`corpus-eval.txt` 中 100 个盲测片段，每片段 1,024 词元，共 `102,400` 词元，使用上游 `llama-perplexity`：
  ```bash
  llama-perplexity -m <model.gguf> -f corpus-eval.txt \
    --kl-divergence --kl-divergence-base base-bf16nvfp4-c1024-100ch.bin \
    --override-kv inkling2.expert_used_count=int:<K> \
    --chunks 100 -c 1024 -ngl 99 -fa on
  ```
- **Unsloth 头部等价转换**：Unsloth GGUF 使用合并前的 `inkling2_loop` 架构模式；测试 `llama-perplexity` 和 Android `llama.cpp` 前，将元数据/张量名逐位等价地改为 `inkling2`，**未修改任何权重字节**。

### B. 清理 RAM 后的设备端测试（Samsung Galaxy S24 Ultra，12 GB）
- **每个模型前重置内存**：执行 `killall`、`am kill-all`、`pm trim-caches 4G`，等待 2 秒，记录 `/proc/meminfo`（`MemAvailable = 5.2–6.4 GiB`）。
- **Tarkh 引擎**：`quanta_core --threads 6 --ctx 4096 --no-spec --hot-head tarkh-hot16k-*.bin --hot-head-tau 1.5`，绑定性能核心 `[7,2,3,4,5,6]`。报告第二次预热后的稳态速度、精确 `majflt`（重大缺页次数）以及逐操作 `ms/tok` 分析（`attn_proj`、`moe_q2`、`moe_iq`、`moe_dn`、`lm_head`、`other`）。
- **Unsloth `UD-IQ1_S`（`7.231 GiB`，`K=8`）**：原厂 Android aarch64 `llama-server`（构建 `12572`、Clang 19、`-t 6 -tb 6 -c 4096 -b 512 -ub 512 -np 1 --no-repack`），预填充实测 **`4.50 tok/s`**（`24.47 s` 处理 `110` 词元），随后两次清理 RAM 的运行均在解码时触发 Android LMK OOM。`7.23 GiB` 权重加 KV 与计算缓冲区超过了 12 GB Android 设备约 `6.5 GiB` 的常驻内存门槛。

---

## 2. 完整模型精度与速度矩阵（Tarkh 对比 Unsloth）

| 模型 | 大小 | 专家数 / `K` | 平均 KLD ↓ | Top-1 匹配 ↑ | RMS Δp ↓ | S24 Ultra（12 GB）解码 | 适用设备 |
|---|---:|---:|---:|---:|---:|---:|---|
| **`Inkling-2-Mini-Tarkh-REAP-80E-K4.gguf`** | **4.27 GiB** | 80E / `K=4` *（蒸馏）* | 0.3051 | 82.75% | 17.07% | **25.48 tok/s** *(majflt=0)* | 8–12 GB 手机（最快、最小） |
| **`Inkling-2-Mini-Tarkh-Pocket-K6.gguf`** | **5.60 GiB** | 128E / `K=6` | 0.2089 | 85.13% | 14.08% | *内存常驻* | 8–12 GB 手机、Pi 5（8 GB） |
| **`Inkling-2-Mini-Tarkh-128E-K4-Pocket.gguf`** | **5.61 GiB** | 128E / `K=4` *（蒸馏）* | 0.2520 | 83.78% | 15.53% | **19.70 tok/s** *(majflt=0)* | 8–12 GB 手机（`100% IQ1_XS` 参考） |
| **`Inkling-2-Mini-Tarkh-Apex-Speed-K6.gguf`** | **6.39 GiB** | 128E / `K=6` | **0.1537** | **87.41%** | 12.19% | **22.65 tok/s** *(majflt=0)* | 12 GB 旗舰（速度/质量平衡） |
| **`Inkling-2-Mini-Tarkh-128E-K4-Apex.gguf`** | **6.43 GiB** | 128E / `K=4` *（蒸馏）* | 0.1964 | 85.85% | 13.41% | **23.65 tok/s** *(majflt=0)* | 12 GB 旗舰（最快完整 128E） |
| **`Inkling-2-Mini-Tarkh-Prism-K6.gguf`** ★ | **6.47 GiB** | 128E / `K=6` | **0.1287** | **88.47%** | **10.75%** | *12 GB 内存常驻* | 12 GB 旗舰（`< 6.5 GiB` 最佳质量） |
| **`Inkling-2-Mini-Tarkh-Apex-Quality-K6.gguf`** | **6.75 GiB** | 128E / `K=6` | 0.1270 | 88.29% | 10.97% | — | 12–16 GB 手机、Pi 5（16 GB） |
| **`Inkling-2-Mini-Tarkh-128E-K4-AllQ2.gguf`** | **7.25 GiB** | 128E / `K=4` *（蒸馏）* | 0.1745 | 86.42% | 12.49% | 7.95 tok/s *(163k majflt)* | 16 GB 手机与 Pi 5（16 GB）, 0 `IQ1` |
| **`Inkling-2-Mini-Tarkh-AllQ2-K6.gguf`** | **7.25 GiB** | 128E / `K=6` | 0.1232 | 88.50% | 10.87% | *建议 16 GB 以上* | 16 GB 手机与 Pi 5（16 GB）, 100% NEON `Q2_0` |
| **`Inkling-2-Mini-Tarkh-Prism-Max-K6.gguf`** ★ | **7.26 GiB** | 128E / `K=6` (`K=8`) | **0.0981** (`0.0809`) | **89.62%** (`90.54%`) | **9.20%** (`8.47%`) | *建议 16 GB 以上* | 16 GB 手机、Pi 5（16 GB）、桌面 |
| *Unsloth `UD-IQ1_S` (Unsloth 最小量化)* | *7.23 GiB* | *128E / `K=8` (`K=6` / `K=4`)* | *0.0675 (`0.0836` / `0.1559`)* | *91.44% (`90.43%` / `87.11%`)* | *7.57%* | *12 GB 上 OOM / LMK（预填充 `4.50` t/s）* | *仅桌面 / GPU / 16 GB 以上* |

---
## 3. 上下文扩展（`2k → 128k`）与多输入长度预填充（`128 / 256 / 512`）

### A. `Inkling-2-Mini-Tarkh-Apex-Speed-K6` (`6.39 GiB`, 128E, `K=6`)

| 上下文 | 精确稠密解码 | 长上下文加速实时解码 | `128k` 注意力（`精确` → `加速`） | 冷 KV 溢写（`Q8` → `Q4`） | Android `MemAvailable` |
|---:|---:|---:|---:|---:|---:|
| **2k** | **15.9 tok/s** *（短上下文 22.65）* | **17+ tok/s** | 14.8 ms → ~10 ms | 0 MiB | 4.8–5.2 GiB |
| **8k** | **13.3 tok/s** | **11.76 tok/s** *(完整 K=6)* | 27.2 ms → **13.1 ms** | 0 MiB | 4.8–5.3 GiB |
| **32k** | 9.30 tok/s | **10.84 tok/s** *(完整 K=6)* | 59.6 ms → **14.5–15.6 ms** | 408 MiB → **216 MiB** | 4.8–5.3 GiB |
| **64k** | 6.36 tok/s | **11.91 tok/s** *(完整 K=6)* | 109.3 ms → **16.6 ms** | 952 MiB → **504 MiB** | 4.8–5.3 GiB |
| **128k** | 3.68 tok/s | **10.65 tok/s** *(完整 K=6)* | 151.7–221.8 ms → **17.9–18.0 ms** | 2,040 MiB → **1,080 MiB (-47%)** | **4.8–5.6 GiB** |

### B. `Inkling-2-Mini-Tarkh-REAP-80E-K4`（`4.27 GiB`，蒸馏 80E，`K=4` — 零重大缺页移动模型）

- **CPU + Adreno 750 Vulkan 混合预填充（全部输入长度均 `majflt = 0`）**：
  - `128` 词元： **`27.23 tok/s`** (`4.70 s`, `majflt = 0`)
  - `256` 词元： **`22.30 tok/s`** (`11.48 s`, `majflt = 0`)
  - `512` 词元： **`20.56 tok/s`** (`24.90 s`, `majflt = 0`)

| 上下文 | 精确稠密解码 | 长上下文加速实时解码 | 注意力（`精确` → `加速`） | 冷 KV 溢写（`Q8` → `Q4`） | Android `MemAvailable` |
|---:|---:|---:|---:|---:|---:|
| **短上下文（`ctx=4096`）** | **25.48 tok/s** *(majflt=0)* | **25.48 tok/s** | 0.9 ms | 0 MiB | **5.80 GiB** |
| **2k** | **12.00 tok/s** | **10.94 tok/s** | 15.1 ms → **13.9 ms** | 0 MiB | **5.82 GiB** |
| **8k** | **12.41 tok/s** | **9.50 tok/s** | 22.2 ms → 23.2 ms | 68 MiB → **36 MiB** | **5.77 GiB** |
| **32k** | 7.99 tok/s | **9.58 tok/s** | 61.7 ms → **22.6 ms** | 476 MiB → **252 MiB** | **5.76 GiB** |
| **64k** | 5.66 tok/s | **11.69 tok/s** | 114.4 ms → **23.4 ms** | 1,020 MiB → **540 MiB** | **5.77 GiB** |
| **128k** | 2.93 tok/s | **10.73 tok/s** | 219.4 ms → **24.9 ms (-88.7%)** | 2,108 MiB → **1,116 MiB (-47%)** | **5.76 GiB** |

> **关于 `Tarkh-Prism-K6`**（`6.47 GiB`，`IQ2_XXS` 核心 + `Q8_0` 注意力）：在骁龙 8 Gen 3（12 GB）上，混合 Vulkan 预填充为 `13.70 tok/s`（`128 tok`、`majflt=0`），`2k` 解码为 `9.63 tok/s`，`8k` 为 `8.47 tok/s`，`32k` 为 `5.09 tok/s`。原因是 `IQ2_XXS` 查表开销，每次遍历比 NEON `SDOT` `Q2_0` 慢约 `3×`。因此 **Apex-Speed-K6（6.39 GiB）**和 **REAP-80E-K4（4.27 GiB）**仍是 12 GB 手机的高速首选；**Prism-K6 / Prism-Max-K6** 更适合追求精度的 16 GB 手机、树莓派 5（16 GB）和桌面。

### 实际生成与隐藏口令检索检查
上游使用法语/Python 提示词，并将口令隐藏在压缩冷存储中。**精确稠密模式**和**应用长上下文加速模式**都达到 **100% 精确口令检索**，给出清晰法语解释和有效 Python 代码。

---

## 4. 温度与电池监测（连续 3 分钟压力测试）

连续执行：`5×64` 词元 CPU 解码 → `4×128` 词元 CPU+GPU 混合预填充 → 完整 `8k→128k` 加速模式扫描 → 冷却 15 秒。

| 阶段 | 电量 | 电池温度 | CPU 芯片 | GPU 芯片 | 可用 RAM | 持续吞吐量 |
|---|---:|---:|---:|---:|---:|---|
| 空闲基线 | 71% | **31.9 °C** | 37.1 °C | 38.0 °C | 4.25 GiB | — |
| CPU 解码后 (`5×64`) | 71% | **32.5 °C** *(+0.6 °C)* | 65.3 °C | 57.0 °C | 4.80 GiB | **18.23 tok/s** |
| CPU+GPU 混合预填充后 | 71% | **33.9 °C** *(+2.0 °C)* | 58.6 °C | 53.1 °C | 5.48 GiB | **18.71 tok/s** |
| `8k→128k` 加速扫描后 | 71% | **34.5 °C** *(+2.6 °C)* | 56.7 °C | 54.3 °C | **5.88 GiB** | **`17.9 ms` attn · `9.45–10.65 tok/s`** |
| 冷却 15 秒后 | 71% | **34.6 °C** | **45.0 °C** | **44.9 °C** | 5.79 GiB | 温度快速恢复 |

- **能效**：持续解码时系统总功率约 `5.7 W`（`3,850 mV`，USB 涓流充电下电池净电流 `-822 mA`）。上游据此推算，5,000 mAh 电池可连续生成约 **3.4 小时**；完整 3 分钟压力测试电量下降 **不足 1%**，且**未发生温控降频**。
