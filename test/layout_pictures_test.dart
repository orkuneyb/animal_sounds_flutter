import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/widgets/animal_picture.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';

/// Pictures in lists and grids are decoded small enough to save memory and
/// large enough to stay sharp.
void main() {
  setUpAll(loadAppFonts);

  test('the decoded width covers the shown pixels', () {
    expect(AnimalPicture.decodeWidth(52, 3), 160);
    expect(AnimalPicture.decodeWidth(64, 2), 128);
    // Large pictures use the file as it is; it is never enlarged.
    expect(AnimalPicture.decodeWidth(200, 3), isNull);
  });

  final pages = <String, Widget Function()>{
    'dashboard': () => const ParentDashboardPage(),
    'today': () => const TodayPage(),
    'animals': () => const AnimalListPage(),
    'favourites': () => const FavoritesPage(),
    'credits': () => const CreditsPage(),
  };

  for (final MapEntry(key: name, value: page) in pages.entries) {
    for (final (width, ratio) in [(320.0, 1.5), (411.0, 2.625), (800.0, 2.0)]) {
      testWidgets('$name at $width px, ratio $ratio', (tester) async {
        await pumpPage(tester, page(),
            language: 'en-US', width: width, devicePixelRatio: ratio);
        await scrollThrough(tester);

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
          // A landscape fills its box from top to bottom.
          if (provider case ResizeImage(:final height?)) {
            expect(height, greaterThanOrEqualTo((box.height * ratio).floor()));
            expect(height, lessThan(box.height * ratio + 32));
            continue;
          }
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
}
