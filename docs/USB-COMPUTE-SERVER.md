# 将手机用作 USB-C 计算服务器（VS Code、OpenCode、Claude Code）

**Tarkh** 可将现代 Android 手机变成**完全私密、无需云端、兼容 OpenAI 的 USB 推理服务器**（上游在骁龙 8 Gen 3 上报告 `20–25+ tok/s`，最高 `128k` 上下文）。

通过 USB-C 连接手机，即可让 **OpenCode（VS Code 或终端）**、**Claude Code**、**Continue.dev**、**Aider** 或任意 OpenAI SDK 直接使用手机推理。

---

## 快速开始（30 秒）

### 1. 启用 USB 调试并打开 Tarkh
1. 在 Android 的 **设置 → 开发者选项 → USB 调试** 中启用调试，再连接 USB-C。
2. 打开 **Tarkh** 并加载快速模型（推荐： `Inkling-2-Mini-Tarkh-REAP-80E-K4.gguf` 或 `Inkling-2-Mini-Tarkh-Apex-Speed-K6.gguf`）。
3. 点击 **模型与引擎 → USB 服务器**，界面会显示：
   - **ADB 转发命令**： `adb -d forward tcp:8080 tcp:<phone_port>`
   - **OpenAI API 基础地址**： `http://127.0.0.1:8080/v1`
   - 本会话新生成的 **API 密钥**（仅保存在 RAM，不落盘），以及 OpenCode 配置的一键复制按钮。

### 2. 在电脑上用一条命令建立 USB 隧道
```bash
./bin/tarkh-usb-connect.sh <phone_port>
```
*（也可手动执行：`adb -d forward tcp:8080 tcp:<phone_port>`）*

验证连接：
```bash
curl -s http://127.0.0.1:8080/v1/models \
  -H "Authorization: Bearer <SESSION_API_KEY>"
```

---

## 连接 OpenCode（VS Code 集成终端或 CLI）

> **移动端速度提示：** OpenCode 默认 `build` 智能体每轮会注入约 10,000–12,000 词元的云端工具定义。可使用下方轻量 `"phone"` 智能体（`"tools": { "*": false }`）减少提示词开销。上游给出的响应时间为 **1–2 秒**，实际受模型、输入长度与设备影响。

将 `tarkh-phone` 服务和 `phone` 智能体加入 `~/.config/opencode/opencode.json`：

```json
{
  "$schema": "https://opencode.ai/config.json",
  "model": "tarkh-phone/Inkling-2-Mini-Tarkh-REAP-80E-K4",
  "provider": {
    "tarkh-phone": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Tarkh 手机 USB 计算",
      "options": {
        "baseURL": "http://127.0.0.1:8080/v1",
        "apiKey": "<SESSION_API_KEY>"
      },
      "models": {
        "Inkling-2-Mini-Tarkh-REAP-80E-K4": {
          "name": "Inkling-2-Mini Tarkh (S24 Ultra USB)",
          "limit": { "context": 32768, "output": 4096 }
        }
      }
    }
  },
  "agent": {
    "phone": {
      "description": "通过 USB-C 使用 Tarkh 的快速低开销编程助手",
      "model": "tarkh-phone/Inkling-2-Mini-Tarkh-REAP-80E-K4",
      "prompt": "你是 Tarkh，通过 USB-C 在手机本地运行的快速编程助手。请简洁、直接、准确地回答。",
      "tools": { "*": false }
    }
  }
}
```

打开 VS Code 终端（或任意终端），执行：
```bash
# 交互式终端聊天
opencode --agent phone

# 或通过 CLI 单次提问
opencode run --agent phone "解释 app.py 中 RateLimiter 的工作原理"
```

---

## 连接 Claude Code、Aider 或 Continue.dev

对于直接支持 OpenAI Chat Completions 的工具（`Aider`、`Continue.dev`、`Codex CLI`、OpenAI Python/JS SDK）：

```bash
export OPENAI_BASE_URL="http://127.0.0.1:8080/v1"
export OPENAI_API_KEY="<SESSION_API_KEY>"
export OPENAI_MODEL="Inkling-2-Mini-Tarkh-REAP-80E-K4"
```

对于 **Claude Code**，通过本机 LiteLLM 桥接 Anthropic 与 OpenAI 接口：
```bash
litellm --model openai/Inkling-2-Mini-Tarkh-REAP-80E-K4 \
  --api_base http://127.0.0.1:8080/v1 \
  --api_key "<SESSION_API_KEY>" \
  --port 4000

ANTHROPIC_BASE_URL=http://127.0.0.1:4000 claude
```

---

## 访问边界与断开连接

- 手机服务**仅绑定 `127.0.0.1`**，不直接暴露到 Wi-Fi 或局域网。
- 使用实体 USB 连接，通过 `adb forward` 访问。从 Tarkh 应用启动时还需提供本会话的 Bearer 令牌。
- 使用完毕后移除端口转发：
  ```bash
  adb -d forward --remove tcp:8080
  ```
