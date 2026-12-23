import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';
import 'parent_gate_helper.dart';

void main() {
  late List<String> opened;
  late bool canOpen;

  setUpAll(loadAppFonts);

  setUp(() {
    opened = [];
    canOpen = true;
    ExternalLinks.setOpenerForTesting((url) async {
      opened.add(url);
      return canOpen;
    });
  });

  tearDown(() => ExternalLinks.setOpenerForTesting(null));

  Future<void> tapPrivacyRow(WidgetTester tester) async {
    await pumpPage(tester, const SettingsPage(), language: 'en-US', width: 360);
    final row = find.text('privacy_policy'.tr());
    await tester.scrollUntilVisible(row, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(row);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('the privacy policy opens only after the parent gate',
      (tester) async {
    await tapPrivacyRow(tester);

    expect(find.byType(ParentGateWidget), findsOneWidget);
    expect(opened, isEmpty);

    await passParentGate(tester);

    expect(opened, [ExternalLinks.privacyPolicyUrl]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('leaving the parent gate opens nothing', (tester) async {
    await tapPrivacyRow(tester);

    await tester.tap(find.text('cancel'.tr()));
    await tester.pumpAndSettle();

    expect(opened, isEmpty);
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('without a browser the address is shown instead', (tester) async {
    canOpen = false;
    await tapPrivacyRow(tester);

    await passParentGate(tester);

    expect(tester.takeException(), isNull);
    expect(find.textContaining(ExternalLinks.privacyPolicyUrl), findsOneWidget);
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  test('the app links to the address given in the Play Console', () {
    expect(ExternalLinks.privacyPolicyUrl,
        'https://orkuneyuboglu.com/animalsounds/privacy-policy.html');
  });

  group('the note for parents', () {
    // What the internet is used for: ads, the purchase, usage statistics and
    // crash reports. The old text said "only to load ads".
    const uses = {
      'en-US': ['ads', 'purchase', 'usage statistics', 'crash reports'],
      'tr-TR': ['reklam', 'satın alma', 'kullanım istatistiği', 'çökme raporu'],
      'ru-RU': ['реклам', 'покупк', 'статистик', 'отчётов о сбоях'],
      'pt-BR': ['anúncios', 'compra', 'estatísticas de uso', 'relatórios de falhas'],
      'hi-IN': ['विज्ञापन', 'खरीदारी', 'आँकड़े', 'क्रैश रिपोर्ट'],
      'es-ES': ['anuncios', 'compra', 'estadísticas de uso', 'informes de fallos'],
      'ar-SA': ['الإعلانات', 'الشراء', 'إحصاءات الاستخدام', 'تقارير الأعطال'],
      'de-DE': ['Werbung', 'Kauf', 'Nutzungsstatistiken', 'Absturzberichte'],
    };
    const onlyForAds = {
      'en-US': 'only used', 'tr-TR': 'yalnızca', 'ru-RU': 'только',
      'pt-BR': 'apenas', 'hi-IN': 'सिर्फ़', 'es-ES': 'solo se usa',
      'ar-SA': 'فقط', 'de-DE': 'wird nur', //
    };

    for (final language in languages) {
      test('says in $language what the internet is used for', () {
        final texts = jsonDecode(
                File('assets/translations/$language.json').readAsStringSync())
            as Map<String, dynamic>;
        final line = (texts['parent_alert_content'] as String)
            .split('\n')
            .lastWhere((line) => line.startsWith('- '));

        for (final use in uses[language]!) {
          expect(line, contains(use));
        }
        expect(line, isNot(contains(onlyForAds[language]!)));
        expect(texts['privacy_policy'], isNotEmpty);
        expect(texts['link_open_failed'], contains('{url}'));
      });
    }
  });
}
