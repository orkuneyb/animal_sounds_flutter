import 'dart:convert';

import 'package:animal_sounds_flutter/pages/daily_discovery_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/pages/weekly_challenge_page.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/daily_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/today/day_photo.dart';
import 'package:animal_sounds_flutter/today/week_sheet.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'screen_sizes.dart';

/// Today in the notebook: the animal of the day and the week.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);
  tearDown(() => AdService().resetEntitlementForTesting());

  Future<void> open(WidgetTester tester,
          {String language = 'tr-TR',
          Size size = const Size(360, 720),
          double systemBar = 0,
          double textScale = 1,
          bool adsRemoved = true,
          Map<String, Object>? saved}) =>
      pumpPage(tester, const TodayPage(),
          language: language,
          width: size.width,
          height: size.height,
          systemBar: systemBar,
          textScale: textScale,
          adsRemoved: adsRemoved,
          saved: saved);

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  }

  testWidgets('the photo shows the animal of the day and opens its page',
      (tester) async {
    await open(tester);
    final animal =
        tester.element(find.byType(TodayPage)).read<DailyProvider>().getDailyAnimal();
    expect(
        find.descendant(
            of: find.byType(DayPhoto), matching: find.text(animal.name.tr())),
        findsOneWidget);
    await tester.tap(find.byType(DayPhoto));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DailyDiscoveryPage), findsOneWidget);
    await close(tester);
  });

  testWidgets('the streak is written below the photo, but not a streak of none',
      (tester) async {
    await open(tester);
    expect(find.text('128 ${'streak_days'.tr()}'), findsOneWidget);
    await close(tester);
    await open(tester, saved: {
      'daily_streak_data': jsonEncode({'currentStreak': 0}),
    });
    expect(find.textContaining('streak_days'.tr()), findsNothing);
    await close(tester);
  });

  testWidgets('the sheet shows every challenge of the week and opens them',
      (tester) async {
    await open(tester);
    final week =
        tester.element(find.byType(TodayPage)).read<ChallengeProvider>();
    expect(week.challenges, isNotEmpty);
    for (final challenge in week.challenges) {
      expect(
          find.descendant(
              of: find.byType(WeekSheet),
              matching: find.text(challenge.titleKey.tr())),
          findsOneWidget);
    }
    await tester.ensureVisible(find.byType(WeekSheet));
    await tester.tap(find.byType(WeekSheet));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(WeeklyChallengePage), findsOneWidget);
    await close(tester);
  });

  testWidgets('it fits on every screen, in every language', (tester) async {
    for (final (size, bars) in screenSizes) {
      for (final language in languages) {
        await open(tester,
            language: language,
            size: size,
            systemBar: bars.bottom,
            textScale: 1.3,
            adsRemoved: false);
        expect(tester.takeException(), isNull, reason: '$size $language');
        final sheet = tester.getRect(find.byType(WeekSheet));
        expect(sheet.left, greaterThanOrEqualTo(0));
        expect(sheet.right, lessThanOrEqualTo(size.width));
        await close(tester);
        AdService().resetEntitlementForTesting();
      }
    }
  });
}
