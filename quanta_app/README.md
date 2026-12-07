# Tarkh Android 应用

Tarkh 使用内置 llama.cpp / Quanta Core 引擎在手机上加载 GGUF 模型。同一聊天界面也能连接兼容 OpenAI API 的服务器，例如 llama-server、Ollama 或局域网中的 Inkling 引擎。

## 在手机上开始使用

1. 打开聊天顶部的模型选择器，选择 **本机模型**。
2. 点击 **导入 GGUF 文件**，选择指令模型。分片模型必须一次选中全部分片；视觉模型还需一并选择兼容的 `mmproj*.gguf`。
3. 模型加载后点击 **开始对话**。导入的模型会保留在模型库中；模型菜单可更换投影器或以纯文本模式加载。

新安装默认使用**简体中文**。在 **设置 → 语言** 中可切换 English 或 Français；已有语言偏好会保留。外观支持跟随系统、浅色和深色主题。

**模型与引擎 → 手机内存** 显示 Android 报告的可用 RAM。加载后显示模型进程的 PSS；若系统只提供 RSS，则显示 RSS。**释放模型内存** 会停止引擎，使 Android 能回收内存。处理器支持 DotProd、i8mm 和向量 FP16 时会选择优化的 ARM 二进制文件。

导入会将文件复制到 Tarkh 私有存储，需预留副本所占空间。初次测试可选择小于 1 GiB 的量化模型和 4,096 词元上下文。**加载设置** 可分别设置预填充和解码线程数，最高 16。预填充的 **自动** 模式会考虑 Android 对进程开放的 CPU 数量。使用 `Inkling-2-Mini-Mobile-K7-Chat.gguf` 时，只要系统允许多个核心，便至少预留一个核心；每个阶段在此限制内使用请求的线程数。能读取最高频率时会选择最快核心。同一回复的预填充与解码先后执行，可复用相同核心。

## 聊天与附件

- 回复流式显示；引擎返回思考内容时显示 **推理过程** 面板。可停止生成、复制文本或继续本地保存的对话。
- 麦克风将识别文字插入草稿，识别语言跟随手机系统。Android 12 或更高版本使用设备端离线语音识别服务，发送前仍可编辑消息。中文离线识别是否可用取决于设备服务与语言包。
- **添加附件** 可打开相册、相机和文档选择器。使用视觉模型时图像直接传入引擎。
- UTF-8 文本、Markdown、CSV、JSON 等以文本发送。Android 可提取 DOCX、PPTX 文本；Android 15 起可提取含文本层的 PDF。扫描 PDF 可转为图像交给视觉模型。
- 单附件上限 8 MiB，单消息附件总量上限 24 MiB。实际可处理文本量受模型上下文窗口限制。
- 可设置回复长度、温度、Top-p、系统提示词、深度思考和推理强度。推理设置的效果取决于模型及引擎。
- 统计显示首词元延迟、解码速率和引擎提供的预填充耗时，并区分推理造成的可见文本延迟；引擎返回缓存数据时也显示复用词元数。
- **模型与引擎 → 保留对话缓存** 最多保存 256 MiB KV 前缀。当对话、模型及配置一致时，下次生成会恢复缓存。引擎在 RAM 中保留活动槽和最多四个恢复点。**更多选项 → 清除对话缓存** 清除已保存与已加载的前缀，历史消息不受影响。

## 通过 USB 从电脑使用 Android 引擎

加载模型，连接电脑并授权 USB 调试，打开 **模型与引擎 → USB 服务器**。界面显示匹配会话端口的 `adb -d forward` 命令和客户端密钥。电脑执行转发后，OpenAI 客户端使用 `http://127.0.0.1:8080/v1` 和模型 `quanta-local`。

```bash
read -rsp 'Tarkh API 密钥：' QUANTA_USB_KEY
curl --fail-with-body http://127.0.0.1:8080/v1/chat/completions \
  -H "Authorization: Bearer $QUANTA_USB_KEY" \
  -H 'Content-Type: application/json' \
  -d '{"model":"quanta-local","messages":[{"role":"user","content":"请用一句话打招呼。"}],"max_tokens":64}'
unset QUANTA_USB_KEY
adb -d forward --remove tcp:8080
```

Android 服务器监听本机回环地址。每次重新加载模型后，须按新端口和密钥重新配置转发。若电脑的 8080 已被占用，将转发命令的第一个 `tcp:8080` 改为 `tcp:0`，ADB 会输出分配的空闲端口；API URL 和移除命令也需使用该端口。

## 测试预填充和解码

连接内置引擎或 llama.cpp 服务器后，打开 **更多选项 → 基准测试**。选择 128–32,768 词元输入长度与解码词元数。每次测量均清空输入缓存，分别显示预填充和解码速率（词元/秒）。若服务器提前停止解码，会报告该测试点实际生成的词元数；结果可复制为 CSV。

上下文需同时容纳输入和输出。若输入 32,768 词元、默认输出 64 词元，应加载支持至少 33,792 词元窗口的模型。超出已加载窗口的测试点会被标出。**加载设置 → KV 缓存格式** 提供 FP16、Q8、Q4；新安装默认 Q8。Q4 占用更少内存，但键和值的精度更低。

## 连接其他引擎

模型选择器中选择 **服务器**，填写 API 地址，例如 Termux 的 `http://127.0.0.1:8080/v1`，或反向代理后的 `https://machine.example/llm/v1`。应用查询 `/v1/models`，也允许手动填写模型 ID。非本机回环地址必须填写 API 密钥；密钥仅在会话内存中保存。服务器支持时可选择 OpenAI 或 llama.cpp/Inkling 推理请求格式。

## 中文版包名与并行安装

本仓库的中文构建使用 `dev.tarkh.cn`，应用名为 **Tarkh 中文版**，可与上游 `dev.quanta.quanta_app` 同时安装。两者使用不同包名与独立数据目录；原版模型需在中文版中重新导入，或通过 Android 分享给 Tarkh 中文版。导出用的 FileProvider authority 按 `${applicationId}.exports` 自动派生，因此不会冲突。

## 构建与测试

Android 构建需要 Flutter 3.50 或更高版本、Android SDK、Java、NDK 28.2.13676358、CMake、Ninja、Git、Python 3 和 `patch`。ARM64 构建会检出并校验 RTorney 的 Inkling-2-Mini 量化模型所用 llama.cpp 源码，再对副本应用 Quanta 优化。首次构建下载固定版本；可通过 `QUANTA_LLAMA_SOURCE` 指定已有的兼容源码目录。APK 面向 Android 8 及更高版本的 ARM64 设备，沿用上游当前的开发签名配置。

```bash
cd quanta_app
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Web 聊天仍可使用服务器模式。通过已有 Inkling 配置启动外部服务器，参见 [`../bin/engine.sh`](../bin/engine.sh)。
