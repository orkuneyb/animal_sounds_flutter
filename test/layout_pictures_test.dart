import 'package:animal_sounds_flutter/pages/collection_page.dart';
import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/search_page.dart';
import 'package:animal_sounds_flutter/pages/tabs/animals_tab.dart';
import 'package:animal_sounds_flutter/pages/tabs/explore_tab.dart';
import 'package:animal_sounds_flutter/pages/tabs/profile_tab.dart';
import 'package:animal_sounds_flutter/services/sound_library.dart';
import 'package:animal_sounds_flutter/widgets/animal_picture.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';

/// Pictures in lists and grids are decoded small enough to save memory and
/// large enough to stay sharp.
void main() {
  setUpAll(loadAppFonts);
  tearDown(() => SoundLibrary.setForTest(null));

  test('the decoded width covers the shown pixels', () {
    expect(AnimalPicture.decodeWidth(52, 3), 160);
    expect(AnimalPicture.decodeWidth(64, 2), 128);
    // Large pictures use the file as it is; it is never enlarged.
    expect(AnimalPicture.decodeWidth(200, 3), isNull);
  });

  final pages = <String, Widget Function()>{
    'dashboard': () => const ParentDashboardPage(),
    'explore': () => const ExploreTab(),
    'home': () => const AnimalsTab(),
    'collection': () => const CollectionPage(),
    'favourites': () => const FavoritesPage(),
    'profile': () => const ProfileTab(),
    'search': () => const SearchPage(),
    'credits': () => const CreditsPage(),
  };

  for (final MapEntry(key: name, value: page) in pages.entries) {
    for (final (width, ratio) in [(320.0, 1.5), (411.0, 2.625), (800.0, 2.0)]) {
      testWidgets('$name at $width px, ratio $ratio', (tester) async {
        await pumpPage(tester, page(),
            language: 'en-US', width: width, devicePixelRatio: ratio);
        if (name == 'search') {
          await tester.enterText(find.byType(TextField), 'wild');
          await tester.pump(const Duration(seconds: 2));
        }
        // The profile shows its pictures at the top.
        if (name != 'profile') await scrollThrough(tester);

        final pictures = find.byType(Image);
        expect(pictures, findsWidgets);
        for (final element in pictures.evaluate()) {
          final provider = (element.widget as Image).image;
          // Pictures are not decoded in tests; the space they get is known.
          final picture = find.descendant(
            of: find.byWidget(element.widget),
            matching: find.byType(RawImage),
          );
          final box = tester.renderObject<RenderBox>(picture.first)
              .constraints
              .biggest;
          final needed = box.shortestSide * ratio;
          if (provider is! ResizeImage) {
            // Decoded in full only when about that many pixels are shown.
            expect(box.width * ratio, greaterThan(AnimalPicture.fileWidth - 32));
            continue;
          }
          expect(provider.width, greaterThanOrEqualTo(needed.floor()));
          expect(provider.width, lessThan(box.width * ratio + 32));
        }
      });
    }
  }

  testWidgets('an animal without a sound asks for no listening',
      (tester) async {
    SoundLibrary.setForTest({'lion'});
    await pumpPage(tester, const CollectionPage(),
        language: 'en-US', width: 411);

    expect(find.byIcon(Icons.hearing_rounded), findsOneWidget);
    expect(find.byIcon(Icons.menu_book_rounded), findsWidgets);
  });
}
