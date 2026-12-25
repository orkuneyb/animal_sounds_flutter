import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';

/// No text may run out of its box on phones of 320 to 411 px, with normal and
/// with large text, in any language of the app.
void main() {
  setUpAll(loadAppFonts);

  final pages = <String, Widget Function()>{
    'dashboard': () => const ParentDashboardPage(),
    'favourites': () => const FavoritesPage(),
    'credits': () => const CreditsPage(),
    'settings': () => const SettingsPage(),
  };

  testWidgets('texts are measured with the real font', (tester) async {
    await pumpPage(tester, const GamesPage(), language: 'en-US', width: 360);
    final title = find.text('Compare').first;
    final size = tester.widget<Text>(title).style!.fontSize!;
    // The test font draws every letter as wide as it is high.
    expect(tester.getSize(title).width, lessThan(size * 'Compare'.length * .8));
  });

  testWidgets('pages without any progress fit as well', (tester) async {
    for (final language in languages) {
      for (final page in const [FavoritesPage(), AnimalListPage()]) {
        await pumpPage(tester, page,
            language: language, width: 320, textScale: 1.3, saved: {});
        expect(tester.takeException(), isNull, reason: '$page $language');
      }
    }
  });

  testWidgets('the empty favourites page speaks the app language',
      (tester) async {
    await pumpPage(tester, const FavoritesPage(),
        language: 'tr-TR', width: 360, saved: {});
    expect(find.textContaining('Kalp ikonuna dokunarak'), findsOneWidget);
    expect(find.textContaining('Tap the heart'), findsNothing);
  });

  for (final MapEntry(key: name, value: page) in pages.entries) {
    testFits(name, page);
  }
}
