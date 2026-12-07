import 'package:flutter_test/flutter_test.dart';
import 'package:quanta_app/data/services/llama_client.dart';
import 'package:quanta_app/data/services/native_engine.dart';
import 'package:quanta_app/data/services/prefs_store.dart';
import 'package:quanta_app/data/services/web_search.dart';
import 'package:quanta_app/domain/models/app_language.dart';
import 'package:quanta_app/domain/models/chat_settings.dart';
import 'package:quanta_app/domain/models/exposure_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('new installations default to Simplified Chinese', () async {
    SharedPreferences.setMockInitialValues({});
    expect(const ChatSettings().language, AppLanguage.zh);
    expect((await PrefsStore().load()).language, AppLanguage.zh);
    expect(AppLanguage.zh.locale.toLanguageTag(), 'zh-CN');
  });

  test(
    'saved English/French and Chinese locale variants are retained',
    () async {
      final store = PrefsStore();
      for (final language in AppLanguage.values) {
        SharedPreferences.setMockInitialValues({});
        await store.save(ChatSettings(language: language));
        expect((await store.load()).language, language);
      }
      for (final code in ['zh', 'zh-CN', 'zh_Hans_CN']) {
        SharedPreferences.setMockInitialValues({'quanta.language': code});
        expect((await store.load()).language, AppLanguage.zh);
      }
    },
  );

  test('translated reasoning labels never change request enum values', () {
    expect(AppLanguage.zh.effortLabel('high'), '高');
    final request = buildChatRequest(
      settings: const ChatSettings(language: AppLanguage.zh, effort: 'high'),
      text: '你好，世界',
    );
    expect(request['reasoning_effort'], 'high');
    expect((request['chat_template_kwargs'] as Map)['effort'], 'high');
    expect(request['model'], 'local');
  });

  test('Chinese validation and exception text preserve diagnostics', () {
    final policy = ExposurePolicy.evaluate(
      host: '192.0.2.1',
      port: 8080,
      apiKey: '',
      language: AppLanguage.zh,
    );
    expect(policy.allowed, false);
    expect(policy.error, contains('API 密钥'));
    expect(
      const LlamaException(
        'English',
        'Français',
        '中文',
      ).localized(AppLanguage.zh),
      '中文',
    );
    expect(
      const LlamaException('remote error: 503').localized(AppLanguage.zh),
      'remote error: 503',
    );
  });

  test(
    'Chinese search context includes citations and original source URLs',
    () {
      final context = WebSearchService.formatSearchContext(
        userPrompt: '测试问题',
        results: const [
          WebSearchResult(
            title: '测试来源',
            url: 'https://example.com/source',
            snippet: '测试摘要',
            domain: 'example.com',
          ),
        ],
        language: AppLanguage.zh,
        now: DateTime(2026, 12, 7),
      );
      expect(context, contains('实时联网搜索结果'));
      expect(context, contains('[1] 测试来源'));
      expect(context, contains('https://example.com/source'));
      expect(context, contains('问题：测试问题'));
    },
  );

  test('Chinese model sizes retain unambiguous binary units', () {
    const model = LocalModel(
      id: 'm',
      name: '中文模型.gguf',
      bytes: 1073741824,
      isProjector: false,
      parts: 1,
    );
    expect(model.sizeLabel(AppLanguage.zh), '1.00 GiB');
  });
}
