# 简体中文汉化说明与验证记录

## 源码基线

- 上游：https://github.com/RubenTorney/tarkh
- 基线提交：`26485353c3bb569e0a73063ce256b345fe53532c`
- 本地分支：`feat/zh-cn-localization`
- 本次交付为源码及补丁，未推送到上游仓库。

## 已完成的汉化

- Flutter 新增 `AppLanguage.zh` 与 `zh-CN` Locale；新安装默认简体中文，保留已保存的英文/法文偏好。
- 聊天、历史、设置、推理、附件、复制、导出、模型库、内存、线程、校准、USB 服务与基准测试文案。
- 推理强度显示中文，API 仍使用 `none` / `minimal` / `low` / `medium` / `high` / `xhigh` / `max`。
- Android 导入、文档提取、引擎和语音错误三语言化；原生语言通道识别 `zh`、`zh-CN` 等语言代码。
- PDF 页脚、PPTX 提示与页脚本地化；PPTX 增加东亚字体，导出文件名支持 Unicode 字母及数字。PDF 沿用 Android 原生字体回退与 StaticLayout。
- 联网搜索随语言选择中文维基百科与 Accept-Language；中文来源上下文保留原 URL 和引用编号。
- Web HTML、动态提示、错误、ARIA、示例提示词和推理强度全部中文化，增加中文字体回退。
- README、Android / USB / 树莓派 / iOS 使用文档、性能报告与七张 SVG 图表。
- CLI 用法、USB 连接及构建工具中的主要交互提示。机器解析字段、模型文件名、命令参数与底层调试日志保留原格式。

## 验证结果

| 检查 | 结果 |
|---|---|
| Flutter 3.50.2 / Dart 3.14.2，`flutter analyze` | 零问题 |
| `flutter test` | 34 项全部通过，包含默认语言、语言持久化、中英法 UI 切换、请求枚举、中文搜索上下文 |
| `npm test` | 13 项全部通过 |
| `node --check public/app.js` | 通过 |
| Android 全部 8 个 Kotlin 文件直接编译 | 通过（Kotlin 2.2.0、Java 17、Android 35、Flutter engine jar、AndroidX 依赖） |
| NativeStrings 独立 JVM 检查 | 默认中文、中文代码归一、中英法切换断言通过 |
| C++ 内核/解析器单元测试 | 全部通过（ARM64，`-march=armv8.2-a+dotprod+fp16`） |
| 全部 Shell 脚本 `bash -n` | 通过 |
| Python 脚本 `py_compile` | 通过 |
| 文档相对链接 | 通过 |
| SVG XML | 7/7 解析有效 |
| `git diff --check` | 通过 |

## 验证边界

未构建发布 APK，未在 Android 真机上执行完整模型推理、语音、PDF/PPTX 渲染或安装验收；Kotlin 编译检查不等于 Gradle 完整 APK 构建。未做浏览器或 SVG 的完整视觉回归。截图、视频和性能数字为上游原始资料，不代表汉化版重新实测。远程服务器返回的原始错误、用户内容和第三方系统选择器由各自来源决定，不强制改写。

## 使用补丁

```bash
git clone https://github.com/RubenTorney/tarkh.git
cd tarkh
git checkout 26485353c3bb569e0a73063ce256b345fe53532c
git switch -c feat/zh-cn-localization
git apply /path/to/tarkh-zh-CN.patch
cd quanta_app
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
```

构建要求详见 [Android 文档](../quanta_app/README.md)。上游 GitHub Releases 中的 APK 不包含本地尚未推送的汉化改动。
