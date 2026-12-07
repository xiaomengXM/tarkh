import 'package:flutter/widgets.dart';

enum AppLanguage {
  en,
  fr,
  zh;

  /// Accepts saved language codes and Android/BCP 47 locale tags.
  static AppLanguage fromCode(String? code) =>
      switch (code?.toLowerCase().replaceAll('_', '-').split('-').first) {
        'en' => en,
        'fr' => fr,
        _ => zh,
      };

  Locale get locale => this == zh ? const Locale('zh', 'CN') : Locale(name);

  String text(String english, String french, String chinese) => switch (this) {
    en => english,
    fr => french,
    zh => chinese,
  };

  /// Display labels are independent of the values sent to the engine API.
  String effortLabel(String effort) => switch (effort) {
    'none' => text('None', 'Aucun', '关闭'),
    'minimal' => text('Minimal', 'Minimal', '极低'),
    'low' => text('Low', 'Faible', '低'),
    'medium' => text('Medium', 'Moyen', '中'),
    'high' => text('High', 'Élevé', '高'),
    'xhigh' => text('Very high', 'Très élevé', '极高'),
    'max' => text('Maximum', 'Maximum', '最高'),
    _ => effort,
  };
}

extension AppTranslation on BuildContext {
  AppLanguage get appLanguage =>
      AppLanguage.fromCode(Localizations.localeOf(this).languageCode);

  String tr(String english, String french, String chinese) =>
      appLanguage.text(english, french, chinese);
}
