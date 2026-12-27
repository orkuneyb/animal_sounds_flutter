import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The language of the app: that of the phone, or one that a parent chose.
abstract final class AppLanguage {
  /// Every language by its own name, so that a parent finds theirs whatever
  /// the app speaks now.
  static const Map<String, String> names = {
    'de': 'Deutsch',
    'en': 'English',
    'es': 'Español',
    'pt': 'Português',
    'tr': 'Türkçe',
    'ru': 'Русский',
    'ar': 'العربية',
    'hi': 'हिन्दी',
  };

  static String nameOf(Locale locale) => names[locale.languageCode]!;

  /// False as long as the app follows the phone. easy_localization keeps the
  /// choice under this name.
  static Future<bool> isChosen() async =>
      (await SharedPreferences.getInstance()).containsKey('locale');

  /// What the app speaks when it follows the phone.
  static Locale ofPhone(BuildContext context) =>
      context.supportedLocales.firstWhere(
        (locale) => locale.languageCode == context.deviceLocale.languageCode,
        orElse: () => context.supportedLocales.first,
      );

  /// Speaks [locale] from now on, or with null what the phone speaks.
  static Future<void> choose(BuildContext context, Locale? locale) async {
    if (locale != null) return context.setLocale(locale);
    final app = EasyLocalization.of(context)!;
    await app.resetLocale();
    // Resetting also keeps the language, as if somebody had chosen it.
    await app.deleteSaveLocale();
  }
}
