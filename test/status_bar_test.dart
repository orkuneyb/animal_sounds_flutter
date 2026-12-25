import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/pages/remove_ads_page.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/utils/status_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// Flutter takes a transparent app bar for a dark one and turns the clock and
/// the battery white, which nobody can read on our light pages.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('a page without an app bar does not keep white icons',
      (tester) async {
    Future<Brightness?> iconsOn(Widget page) async {
      await tester.pumpWidget(MaterialApp(
        builder: withDarkStatusBar,
        home: page,
      ));
      await tester.pumpAndSettle();
      return SystemChrome.latestStyle?.statusBarIconBrightness;
    }

    expect(
      await iconsOn(Scaffold(appBar: AppBar(backgroundColor: Colors.black))),
      Brightness.light,
    );
    expect(await iconsOn(const Scaffold()), Brightness.dark);
  });

  for (final Widget page in const [
    AchievementsPage(),
    ComparePage(),
    CreditsPage(),
    FavoritesPage(),
    ParentDashboardPage(),
    QuizPage(),
    RemoveAdsPage(),
    SettingsPage(),
  ]) {
    testWidgets('the status bar can be read on ${page.runtimeType}',
        (tester) async {
      FakeAudio.install();
      await pumpPage(tester, page, language: 'tr-TR', width: 411);
      final style = tester
          .widget<AnnotatedRegion<SystemUiOverlayStyle>>(find
              .descendant(
                of: find.byType(AppBar),
                matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
              )
              .first)
          .value;
      expect(style.statusBarIconBrightness, Brightness.dark);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
