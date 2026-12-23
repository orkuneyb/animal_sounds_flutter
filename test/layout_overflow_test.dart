import 'package:animal_sounds_flutter/pages/collection_page.dart';
import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/search_page.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/pages/tabs/animals_tab.dart';
import 'package:animal_sounds_flutter/pages/tabs/explore_tab.dart';
import 'package:animal_sounds_flutter/pages/tabs/games_tab.dart';
import 'package:animal_sounds_flutter/pages/tabs/profile_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';

/// No text may run out of its box on phones of 320 to 411 px, with normal and
/// with large text, in any language of the app.
void main() {
  setUpAll(loadAppFonts);

  final pages = <String, Widget Function()>{
    'dashboard': () => const ParentDashboardPage(),
    'explore': () => const ExploreTab(),
    'games': () => const GamesTab(),
    'home': () => const AnimalsTab(),
    'collection': () => const CollectionPage(),
    'favourites': () => const FavoritesPage(),
    'profile': () => const ProfileTab(),
    'search history': () => const SearchPage(),
    'search results': () => const SearchPage(),
    'credits': () => const CreditsPage(),
    'settings': () => const SettingsPage(),
  };

  testWidgets('texts are measured with the real font', (tester) async {
    await pumpPage(tester, const GamesTab(), language: 'en-US', width: 360);
    final title = tester.getSize(find.text('Compare').first);
    // The test font draws every letter as wide as it is high.
    expect(title.width, lessThan(20 * 'Compare'.length * 0.8));
  });

  testWidgets('pages without any progress fit as well', (tester) async {
    for (final language in languages) {
      for (final page in const [FavoritesPage(), ProfileTab(), SearchPage()]) {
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
    testFits(name, page, prepare: name != 'search results'
        ? null
        // The English key finds the animal in every language.
        : (tester) async {
            await tester.enterText(find.byType(TextField), 'wild');
            await tester.pump(const Duration(seconds: 2));
          });
  }
}
