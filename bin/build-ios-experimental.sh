#!/usr/bin/env bash
# Experimental iOS (arm64) build script for quanta_core.
# Must be run on macOS with Xcode Command Line Tools installed.
# Produces a static library (libquanta_core.a) and an XCFramework for Flutter/Swift iOS integration.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="${ROOT_DIR}/build/ios-experimental"
mkdir -p "${OUT_DIR}"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "错误：iOS arm64 构建需要 macOS 和 Xcode SDK（xcrun --sdk iphoneos）。"
  echo "此脚本为 iOS 开发者提供实验性的可移植构建流程。"
  exit 1
fi

SDK_PATH="$(xcrun --sdk iphoneos --show-sdk-path)"
CLANGXX="$(xcrun --sdk iphoneos --find clang++)"

echo "[quanta_core iOS 实验版] 正在编译静态 C++17 ARM64 NEON+DotProd 引擎..."
"${CLANGXX}" -std=c++17 -O3 -ffast-math -fno-finite-math-only \
  -arch arm64 -isysroot "${SDK_PATH}" -miphoneos-version-min=16.0 \
  -mcpu=apple-a16 -DQUANTA_IOS_EXPERIMENTAL=1 \
  -c "${ROOT_DIR}/quanta_core/main.cpp" \
  -o "${OUT_DIR}/quanta_core_ios.o"

ar rcs "${OUT_DIR}/libquanta_core.a" "${OUT_DIR}/quanta_core_ios.o"

echo "[quanta_core iOS 实验版] 已构建 ${OUT_DIR}/libquanta_core.a"
echo "注意：iOS 应将 quanta_core 作为进程内静态库（C FFI / Flutter FFI）集成"
echo "而不是启动子进程（iOS 沙盒禁止 fork/exec）。"
