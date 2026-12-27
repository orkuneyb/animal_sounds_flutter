import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/paper_rows.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/services/app_language.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// Where a parent chooses the language of the app. It is spoken at once, by
/// every page and by the voice.
class LanguagePage extends StatefulWidget {
  const LanguagePage({super.key});

  @override
  State<LanguagePage> createState() => _LanguagePageState();
}

class _LanguagePageState extends State<LanguagePage> {
  /// Null until it is known whether the app follows the phone.
  bool? _chosen;

  @override
  void initState() {
    super.initState();
    _look();
  }

  Future<void> _look() async {
    final chosen = await AppLanguage.isChosen();
    if (mounted) setState(() => _chosen = chosen);
  }

  Future<void> _choose(Locale? locale) async {
    setState(() => _chosen = locale != null);
    await AppLanguage.choose(context, locale);
  }

  @override
  Widget build(BuildContext context) => PaperPage(
        title: 'language_settings'.tr(),
        child: PaperScroll(children: [
          PaperRows(seed: 6, children: [
            _row(
              'phone_language'.tr(),
              text: AppLanguage.nameOf(AppLanguage.ofPhone(context)),
              on: _chosen == false,
              onTap: () => _choose(null),
            ),
            for (final code in AppLanguage.names.keys)
              for (final locale in context.supportedLocales)
                if (locale.languageCode == code)
                  _row(
                    AppLanguage.nameOf(locale),
                    on: _chosen == true && context.locale == locale,
                    onTap: () => _choose(locale),
                  ),
          ]),
        ]),
      );

  Widget _row(String title,
          {String? text, required bool on, required VoidCallback onTap}) =>
      Semantics(
        inMutuallyExclusiveGroup: true,
        checked: on,
        child: PaperRow(
          on
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_unchecked_rounded,
          color: on ? Tones.leafDark : KraftPaper.ink,
          title: title,
          text: text,
          end: const SizedBox.shrink(),
          onTap: onTap,
        ),
      );
}
