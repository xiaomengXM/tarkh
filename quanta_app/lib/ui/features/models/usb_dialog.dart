import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/services/native_engine.dart';
import '../../../domain/models/app_language.dart';

class UsbDialog extends StatefulWidget {
  const UsbDialog({super.key, required this.session});

  final EngineSession session;

  @override
  State<UsbDialog> createState() => _UsbDialogState();
}

class _UsbDialogState extends State<UsbDialog> {
  bool _showKey = false;

  void _copy(String label, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.tr('$label copied', '$label copié', '已复制$label')),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final command = 'adb -d forward tcp:8080 tcp:${widget.session.port}';
    const endpoint = 'http://127.0.0.1:8080/v1';
    final key = widget.session.key;

    final openCodeConfig =
        '{\n'
        '  "provider": {\n'
        '    "quanta-phone": {\n'
        '      "npm": "@ai-sdk/openai-compatible",\n'
        '      "options": {\n'
        '        "baseURL": "$endpoint",\n'
        '        "apiKey": "$key"\n'
        '      },\n'
        '      "models": { "quanta-local": { "name": "Tarkh Phone GPU" } }\n'
        '    }\n'
        '  }\n'
        '}';

    final claudeEnv =
        '$command\n'
        'export OPENAI_BASE_URL="$endpoint"\n'
        'export OPENAI_API_KEY="$key"\n'
        'export OPENAI_MODEL="quanta-local"';

    final curlCmd =
        'curl -s $endpoint/chat/completions \\\n'
        '  -H "Authorization: Bearer $key" \\\n'
        '  -H "Content-Type: application/json" \\\n'
        '  -d \'{"model":"quanta-local","messages":[{"role":"user","content":"Hello from USB GPU!"}]}\'';

    return AlertDialog(
      title: Text(
        context.tr(
          'USB Compute Server (External Phone GPU)',
          'Serveur de calcul USB (GPU externe)',
          'USB 计算服务器（手机外置 GPU）',
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr(
                'Use this phone as a private external inference server over USB3 for Claude Code, OpenCode, Continue, or any OpenAI-compatible tool.',
                'Utilisez ce téléphone comme serveur d’inférence externe privé en USB3 pour Claude Code, OpenCode, Continue ou tout outil compatible OpenAI.',
                '通过 USB3 将本机用作私密的外部推理服务器，连接 Claude Code、OpenCode、Continue 或其他兼容 OpenAI 的工具。',
              ),
            ),
            const SizedBox(height: 10),
            _copyable(
              context.tr(
                '1. USB tunnel (ADB)',
                '1. Tunnel USB (ADB)',
                '1. USB 隧道（ADB）',
              ),
              command,
            ),
            _copyable(
              context.tr(
                '2. OpenAI Base URL',
                '2. Adresse API OpenAI',
                '2. OpenAI API 基础地址',
              ),
              endpoint,
            ),
            _copyable(
              context.tr('3. Model ID', '3. Identifiant du modèle', '3. 模型 ID'),
              'quanta-local',
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(
                      'Session API key',
                      'Clé API de cette session',
                      '会话 API 密钥',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                IconButton(
                  tooltip: context.tr(
                    'Show or hide API key',
                    'Afficher ou masquer la clé',
                    '显示或隐藏 API 密钥',
                  ),
                  icon: Icon(
                    _showKey
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () => setState(() => _showKey = !_showKey),
                ),
                IconButton(
                  tooltip: context.tr(
                    'Copy API key',
                    'Copier la clé API',
                    '复制 API 密钥',
                  ),
                  icon: const Icon(Icons.copy_outlined),
                  onPressed: () =>
                      _copy(context.tr('API key', 'Clé API', 'API 密钥'), key),
                ),
              ],
            ),
            if (_showKey)
              SelectableText(
                key,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
              ),
            const Divider(height: 20),
            Text(
              context.tr(
                '1-tap presets for dev tools',
                'Configurations prêtes à coller',
                '开发工具一键配置',
              ),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _copy(
                    context.tr(
                      'OpenCode config',
                      'Configuration OpenCode',
                      'OpenCode 配置',
                    ),
                    openCodeConfig,
                  ),
                  icon: const Icon(Icons.code_rounded, size: 16),
                  label: const Text('OpenCode JSON'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _copy(
                    context.tr(
                      'Shell / Claude env',
                      'Variables Shell / Claude',
                      'Shell / Claude 环境变量',
                    ),
                    claudeEnv,
                  ),
                  icon: const Icon(Icons.terminal_rounded, size: 16),
                  label: Text(
                    context.tr('Shell / CLI', 'Shell / CLI', '终端 / CLI'),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _copy(
                    context.tr('curl test', 'Test curl', 'curl 测试'),
                    curlCmd,
                  ),
                  icon: const Icon(Icons.bolt_rounded, size: 16),
                  label: Text(context.tr('curl test', 'Test curl', 'curl 测试')),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              context.tr(
                'Tip: Keep the model loaded. Remove the USB tunnel with: adb -d forward --remove tcp:8080',
                'Astuce : gardez le modèle chargé. Fermez le tunnel avec : adb -d forward --remove tcp:8080',
                '提示：请保持模型加载。使用以下命令移除 USB 隧道：adb -d forward --remove tcp:8080',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Done', 'Terminer', '完成')),
        ),
      ],
    );
  }

  Widget _copyable(String title, String value) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    title: Text(title),
    subtitle: SelectableText(
      value,
      style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
    ),
    trailing: IconButton(
      tooltip: context.tr('Copy $title', 'Copier $title', '复制$title'),
      onPressed: () => _copy(title, value),
      icon: const Icon(Icons.copy_outlined),
    ),
  );
}
