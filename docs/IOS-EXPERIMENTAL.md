# iOS / iPhone 实验性移植指南

> **状态：实验性，尚未在真实 iOS 硬件上测试。**
> 上游将零依赖 C++17 + ARM64 NEON（`vdotq_s32`）的 `quanta_core` 做了 Apple Silicon / iOS 源码适配（`#if defined(__APPLE__)`）。需注意以下限制。

## 已具备的 ARM64 iOS 适配

1. **无寄存器溢写的 ARM64 NEON 内核**（`kernels.hpp`、`batch_kernels.hpp`）：`PackedQ4_0`、`Q2_0`、`IQ1_XS`、`IQ1_XXS`、`matvec_q8_0_k64` 和 `step_batch` 4×4 GEMM 等热点使用标准 ARMv8.2-A `arm_neon.h` 内建函数（`vdotq_s32`、`vcvt_f32_f16`、`vfmaq_f32`）。这些指令可在 Apple A15 / A16 / A17 Pro / A18 Pro CPU 原生执行，其 LPDDR5X 带宽通常为 `50–68 GB/s`。
2. **苹果性能核心线程支持**（`pool.hpp`）：在 `#if defined(__APPLE__)` 下，`detect_fast_cpus()` 查询 `sysctlbyname("hw.perflevel0.physicalcpu")` 以确定性能核心（P 核）；`pin_current_thread()` 请求 `pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0)`。
3. **POSIX 内存与分页 KV 溢写**（`gguf.hpp`、`kv_store.hpp`、`calibrate.hpp`）：GGUF 权重的 `mmap(MAP_PRIVATE)` 及已取消链接文件的 `mmap(MAP_SHARED)` NAND KV 溢写可在 Darwin/APFS 原生使用。Linux 专属的 `posix_fadvise`、`/proc/meminfo` 使用条件编译隔离，苹果内存容量通过 `hw.memsize` 获取。
4. **设备自动校准**（`calibrate.hpp`）：用 64 MiB DRAM 读取基准遍历 P 核线程数，计算各 iPhone 的 `threads`、`ctx`、`kv_ram_hot` 建议值。

## iOS 平台限制

1. **不能创建子进程（`fork` / `exec`）**：Android 应用可将 `libquanta_core.so` 作为隔离子进程启动，iOS 则不能启动子可执行文件。应使用 `bin/build-ios-experimental.sh` 编译静态库 `libquanta_core.a`，在应用进程的后台 `std::thread` 内调用 `QuantaHttpServer`（监听 `127.0.0.1:<port>`），或通过 Dart FFI 暴露 C ABI 入口。
2. **Jetsam 内存限制**：`Inkling-2-Mini-Tarkh-Apex-Speed-K6.gguf` 为 **6.39 GiB**，`Inkling-2-Mini-Tarkh-REAP-80E-K4.gguf` 为 **4.27 GiB**。上游建议使用 **iPhone 15 Pro / 16 Pro / 16 Pro Max（8 GB RAM）**，在 Xcode 启用 `com.apple.developer.kernel.increased-memory-limit` 权限，依靠 `mmap` 按需分页和 `PagedKvStore` APFS NAND 溢写（`--kv-ram-hot 4096`）。6 GB iPhone 运行 6.4 GiB 模型可能触发 Jetsam，需改用更小量化模型。这些是移植建议，不是已经完成的真机验证。
3. **GPU 预填充后端（Metal 路线）**：Android 通过运行时 Vulkan 1.3（`adreno_vk.hpp`）做零拷贝 UMA GPU 预填充；iOS 下 `QC_HAS_VULKAN` 会排除 Vulkan，使用纯 CPU 模式。上游提出未来可实现匹配 `shaders/gemm_packed_q4_0.comp` 的 Metal 计算内核（约 120 行 `.metal` 加 Objective-C++ 封装），利用 Apple Silicon 的统一内存架构；当前仓库尚未完成此 Metal 后端。

## 在 macOS 上构建（实验性）

```bash
chmod +x bin/build-ios-experimental.sh
./bin/build-ios-experimental.sh
```
