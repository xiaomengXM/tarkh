#!/usr/bin/env bash
# Connect your laptop/workstation to Tarkh running on an Android phone over USB-C.
# Usage:
#   ./bin/tarkh-usb-connect.sh [PHONE_PORT] [LOCAL_PORT]
# Example:
#   ./bin/tarkh-usb-connect.sh 8080 8080
set -euo pipefail

PHONE_PORT="${1:-8080}"
LOCAL_PORT="${2:-8080}"

if ! command -v adb >/dev/null 2>&1; then
  echo "错误：PATH 中找不到 adb。"
  echo "请安装 Android Platform Tools： https://developer.android.com/tools/releases/platform-tools"
  exit 1
fi

DEVICE_LINE="$(adb devices -l | awk 'NR>1 && $2=="device" {print; exit}')"
if [[ -z "$DEVICE_LINE" ]]; then
  echo "未通过 USB 检测到已授权的 Android 设备。"
  echo "1. 用 USB-C 连接手机"
  echo "2. 在 设置 -> 开发者选项 -> USB 调试 中启用 USB 调试"
  echo "3. 在手机屏幕上接受 RSA 调试授权"
  exit 1
fi

echo "找到 USB 设备： ${DEVICE_LINE}"
adb -d forward "tcp:${LOCAL_PORT}" "tcp:${PHONE_PORT}" >/dev/null
echo "USB 隧道已建立： http://127.0.0.1:${LOCAL_PORT}/v1  -->  Phone:127.0.0.1:${PHONE_PORT}"

AUTH_ARGS=()
if [[ -n "${TARKH_API_KEY:-}" ]]; then
  AUTH_ARGS=(-H "Authorization: Bearer ${TARKH_API_KEY}")
fi

echo ""
echo "正在检查 /v1/models..."
if RESP="$(curl -fsS --max-time 5 "${AUTH_ARGS[@]}" "http://127.0.0.1:${LOCAL_PORT}/v1/models" 2>/dev/null)"; then
  echo "服务器已就绪： ${RESP}"
  echo ""
  echo "下一步（在 VS Code / 终端中运行 OpenCode）："
  echo "  opencode --agent phone"
  echo ""
  echo "使用完成后移除转发："
  echo "  adb -d forward --remove tcp:${LOCAL_PORT}"
else
  echo "隧道已转发，但手机端口没有服务器响应： ${PHONE_PORT} yet."
  echo "请在手机 Tarkh 应用中点击 模型与引擎 -> USB 服务器，确认端口号。"
  echo "如果应用显示了会话 API 密钥，请运行："
  echo "  TARKH_API_KEY=<key> ./bin/tarkh-usb-connect.sh <phone_port> ${LOCAL_PORT}"
fi
