import 'package:animal_sounds_flutter/pages/tabs/explore_tab.dart';
import 'package:animal_sounds_flutter/pages/tabs/games_tab.dart';
import 'package:animal_sounds_flutter/pages/tabs/profile_tab.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';

/// The title in the coloured bar of a tab stands 20 px from the side where
/// reading begins: the right one in Arabic, the left one elsewhere.
void main() {
  setUpAll(loadAppFonts);

  const width = 360.0;
  const tabs = <String, Widget>{
    'tab_explore': ExploreTab(),
    'tab_games': GamesTab(),
    'profile_greeting': ProfileTab(),
  };

  for (final MapEntry(key: name, value: tab) in tabs.entries) {
    for (final language in ['ar-SA', 'en-US']) {
      testWidgets('$name in $language', (tester) async {
        await pumpPage(tester, tab, language: language, width: width);
        final title = find.descendant(
            of: find.byType(FlexibleSpaceBar), matching: find.text(name.tr()));

        void expectPlace() {
          final left = tester.getTopLeft(title).dx;
          final right = width - tester.getTopRight(title).dx;
          expect(language == 'ar-SA' ? right : left, moreOrLessEquals(20));
          expect(language == 'ar-SA' ? left : right, greaterThan(20));
        }

        expectPlace();

        // The same in the low bar of a scrolled page.
        await tester.dragFrom(const Offset(180, 600), const Offset(0, -300));
        await tester.pumpAndSettle();
        expectPlace();
      });
    }
  }
}
