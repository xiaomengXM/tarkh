# 在树莓派上运行 Tarkh（Pi 5 / Pi 4，Linux ARM64）

Tarkh 的零依赖 C++20 + ARM64 NEON（`vdotq_s32`）引擎 `quanta_core` 提供不使用 `i8mm` 的构建路径，可在 **Raspberry Pi 5（BCM2712 Cortex-A76，ARMv8.2-A + DotProd + FP16）** 上原生编译，并支持 Linux 大页（`MADV_HUGEPAGE`）、`--mlock` 和两阶段 Hot-16k `lm_head`。

## Pi 5（8 GB / 16 GB）快速开始

```bash
git clone https://github.com/RubenTorney/tarkh.git
cd tarkh

# 1. 为 Cortex-A76 原生编译（armv8.2-a+dotprod+fp16）
chmod +x bin/build-linux-arm64.sh
./bin/build-linux-arm64.sh

# 2. 自动校准树莓派的 LPDDR4X 带宽和线程数
./quanta_core_arm64 --calibrate

# 3. 从 Hugging Face 下载移动端/边缘端 GGUF 模型及 Hot-16k 候选表
# https://huggingface.co/RTorney/Inkling-2-Mini-Tarkh-Mobile

# 4. 启动兼容 OpenAI 的服务：Hot-16k lm_head、锁页及最高 128k 分页 KV
# --mlock 适用于 16 GB Pi 5；8 GB 设备请去掉该参数
./quanta_core_arm64 --server --host 127.0.0.1 --port 8080 \
  --model Inkling-2-Mini-Tarkh-Apex-Speed-K6.gguf \
  --no-spec --hot-head tarkh-hot16k-inkling2.q4_0.bin --hot-head-tau 1.5 \
  --mlock --threads 4 --ctx 131072 --kv-ram-hot 8192 --kv-spill-dir /tmp/kvspill
```

## 硬件说明

- **Pi 5，8 GB RAM**：使用 `mmap` 按需分页和延迟分配的分页 `Q8_0` KV。建议 `--kv-ram-hot 4096`，通过 `--kv-spill-dir` 将冷数据页溢写到 NVMe HAT / USB3 SSD，并省略 `--mlock`。
- **Pi 5，16 GB RAM**：通过 `--mlock` 与 Linux `MADV_HUGEPAGE`，`6.39–7.23 GiB` 模型和完整 `128k` KV（`2.2 GiB`）可全部常驻 LPDDR4X RAM，避免重大缺页（`majflt = 0`）。
- **两阶段 Hot-16k `lm_head`**：`--hot-head <eagle.bin> --hot-head-tau 1.5` 将词表投影延迟降低 `3×–5.5×`，节省 `228 MiB` RAM；上游报告输出完全无损。
- **Pi 4，Cortex-A72，无 `dotprod`**：`./bin/build-linux-arm64.sh` 使用可移植回退路径（`-march=native`）。Pi 5 的 `vdotq_s32` 和更快的 LPDDR4X 明显更快。
- **无需 Vulkan**：缺少 Vulkan 头文件时，Linux ARM64 的 `AdrenoVk` 自动排除，使用无额外依赖的纯 CPU 模式。

以上硬件能力与性能说明沿用上游，汉化版未在树莓派上重新实测。
