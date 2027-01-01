import 'package:animal_sounds_flutter/pages/animals_page.dart';
import 'package:animal_sounds_flutter/pages/front_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/paint_choice_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_pages.dart';
import 'audio_fakes.dart';
import 'layout_harness.dart';

/// Every page on iPhones and iPads: nothing runs out of its box, and because
/// an iPhone has no back button, each page shows a way back below the notch.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);

  // Width, height, what the notch takes and what the home bar takes.
  const phones = {
    'iPhone SE': (375.0, 667.0, 20.0, 0.0),
    'iPhone with a notch': (393.0, 852.0, 59.0, 34.0),
    'iPad mini, sideways': (1133.0, 744.0, 24.0, 20.0),
    'iPad 13 inch': (1032.0, 1376.0, 24.0, 20.0),
  };

  /// The start page and the pages on its board; the board leads away.
  bool isTab(Widget page) =>
      page is FrontPage ||
      page is AnimalsPage ||
      page is MapPage ||
      page is PaintChoicePage ||
      page is GamesPage;

  for (final page in appPages) {
    for (final MapEntry(key: phone, value: (width, height, top, bottom))
        in phones.entries) {
      testWidgets('${page().runtimeType} on $phone', (tester) async {
        for (final language in ['de-DE', 'ar-SA']) {
          final shown = page();
          await pumpPage(
            tester,
            Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: EdgeInsets.only(top: top, bottom: bottom),
                  viewPadding: EdgeInsets.only(top: top, bottom: bottom),
                ),
                child: shown,
              ),
            ),
            language: language,
            width: width,
            height: height,
            devicePixelRatio: 1,
            adsRemoved: false,
          );
          expect(tester.takeException(), isNull, reason: language);
          if (!isTab(shown)) {
            final back = find.byIcon(Icons.arrow_back_rounded).hitTestable();
            expect(back, findsOneWidget, reason: language);
            expect(tester.getTopLeft(back).dy, greaterThanOrEqualTo(top));
          }
          await scrollThrough(tester);
          expect(tester.takeException(), isNull, reason: language);
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(minutes: 1));
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
    }
  }
}
