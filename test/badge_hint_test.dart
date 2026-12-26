import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/widgets/after_rest.dart';
import 'package:animal_sounds_flutter/widgets/rewarded_ad_button.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'layout_harness.dart';
import 'quiz_harness.dart';

/// The hint of a badge is the only reward for an ad outside the quiz. One
/// button at the head of the page gives it, for the next badge that has none:
/// a child who scrolls past twenty badges does not touch it by chance.
void main() {
  setUpAll(loadAppFonts);

  late FakeAds ads;

  /// Opens the badges; the first of them is still locked.
  Future<void> open(WidgetTester tester,
      {bool adsRemoved = false, bool canLoad = true}) async {
    addTearDown(AdService().resetEntitlementForTesting);
    ads = FakeAds.install()..canLoad = canLoad;
    await pumpPage(tester, const AchievementsPage(),
        language: 'en-US', width: 411, height: 915, adsRemoved: adsRemoved);
    await tester.pump(AfterRest.rest);
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  final button = find.byType(RewardedAdButton);

  String hintOf(WidgetTester tester, int i) {
    final badge = tester
        .element(find.byType(AchievementsPage))
        .read<AchievementProvider>()
        .achievements[i];
    return '${'achievement_hint_prefix'.tr()}'
        '${badge.description.tr(args: ['${badge.maxProgress}'])}';
  }

  Future<void> tapFirst(WidgetTester tester) async {
    await tester.pump(AfterRest.rest);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('an ad seen to its end tells how to get the first badge only',
      (tester) async {
    await open(tester);
    expect(button, findsOneWidget);
    expect(find.text(hintOf(tester, 0)), findsNothing);
    await tapFirst(tester);
    expect(ads.shown, hasLength(1));
    expect(find.text(hintOf(tester, 0)), findsNothing);

    await ads.earnReward();
    await ads.close();
    await tester.pump();
    expect(find.text(hintOf(tester, 0)), findsOneWidget);
    expect(find.text(hintOf(tester, 1)), findsNothing);

    // The next one is for the next badge, and the button did not move.
    await tapFirst(tester);
    await ads.earnReward();
    await ads.close();
    await tester.pump();
    expect(ads.shown, hasLength(2));
    expect(find.text(hintOf(tester, 0)), findsOneWidget);
    expect(find.text(hintOf(tester, 1)), findsOneWidget);
    await close(tester);
  });

  testWidgets('every hint comes into view, and the last ends the button',
      (tester) async {
    await open(tester, adsRemoved: true);
    final place = tester.getRect(button);
    final all = tester
        .element(find.byType(AchievementsPage))
        .read<AchievementProvider>()
        .achievements;
    final secrets = all.where((badge) => !badge.isUnlocked).length;
    for (var i = 0; i < secrets; i++) {
      // For a badge further down the page moves on to it.
      if (i < 3) expect(tester.getRect(button), place, reason: '$i');
      if (i >= 3) await tester.ensureVisible(button);
      await tapFirst(tester);
      await tester.pump(const Duration(milliseconds: 400));
      final row = tester.getRect(find.text(hintOf(tester,
          all.indexOf(all.where((badge) => !badge.isUnlocked).elementAt(i)))));
      expect(row.bottom, lessThan(915), reason: 'the hint can be read');
    }
    await tester.pump(const Duration(seconds: 1));
    expect(button, findsNothing);
    expect(find.text('???'), findsNothing);
    await close(tester);
  });

  testWidgets('an ad closed early gives nothing and can be tried again',
      (tester) async {
    await open(tester);
    await tapFirst(tester);
    await ads.close();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(hintOf(tester, 0)), findsNothing);
    expect(find.text('ad_reward_received'.tr()), findsNothing);

    await tapFirst(tester);
    expect(ads.shown, hasLength(2));
    await ads.earnReward();
    await ads.close();
    await tester.pump();
    expect(find.text(hintOf(tester, 0)), findsOneWidget);
    await close(tester);
  });

  testWidgets('without an ad it says so and gives nothing', (tester) async {
    await open(tester, canLoad: false);
    await tapFirst(tester);
    expect(ads.shown, isEmpty);
    expect(find.text('ad_not_ready'.tr()), findsOneWidget);
    expect(find.text(hintOf(tester, 0)), findsNothing);
    await close(tester);
  });

  testWidgets('who removed the ads gets the hint without one', (tester) async {
    await open(tester, adsRemoved: true);
    await tapFirst(tester);
    expect(ads.shown, isEmpty);
    expect(find.text(hintOf(tester, 0)), findsOneWidget);
    await close(tester);
  });
}
