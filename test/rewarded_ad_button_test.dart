import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/widgets/after_rest.dart';
import 'package:animal_sounds_flutter/widgets/rewarded_ad_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quiz_harness.dart';

void main() {
  tearDown(() => AdService().resetEntitlementForTesting());

  testWidgets('premium mode grants the reward on tap without an ad',
      (tester) async {
    SharedPreferences.setMockInitialValues({'ads_removed': true});
    final provider =
        PurchaseProvider(prefs: await SharedPreferences.getInstance());
    int? earned;

    await tester.pumpWidget(
      ChangeNotifierProvider<PurchaseProvider>.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(
            body: RewardedAdButton(
              rewardDescription: 'watch_ad_hint',
              placement: 'quiz_hint',
              onRewardEarned: (amount) => earned = amount,
            ),
          ),
        ),
      ),
    );

    // Without EasyLocalization, .tr() returns the key itself.
    expect(find.text('premium_hint'), findsOneWidget);
    expect(find.text('watch_ad_hint'), findsNothing);
    expect(find.byIcon(Icons.play_circle_filled_rounded), findsNothing);

    await tester.pump(AfterRest.rest);
    await tester.tap(find.byType(GestureDetector).first);
    await tester.pump();

    expect(earned, 1);
    expect(tester.takeException(), isNull);
  });

  group('with an ad', () {
    late FakeAds ads;
    late ValueNotifier<bool> showButton;
    late List<String> events;

    /// Opens a page with the button on it, on top of an empty first page.
    Future<void> pumpButton(WidgetTester tester, {bool canLoad = true}) async {
      ads = FakeAds.install()..canLoad = canLoad;
      showButton = ValueNotifier(true);
      events = [];
      SharedPreferences.setMockInitialValues({'ads_removed': false});
      final provider =
          PurchaseProvider(prefs: await SharedPreferences.getInstance());
      await tester.pumpWidget(
        ChangeNotifierProvider<PurchaseProvider>.value(
          value: provider,
          child: const MaterialApp(home: Scaffold()),
        ),
      );
      tester.state<NavigatorState>(find.byType(Navigator)).push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                body: ValueListenableBuilder(
                  valueListenable: showButton,
                  builder: (_, show, _) => show
                      ? RewardedAdButton(
                          rewardDescription: 'watch_ad_hint',
                          placement: 'quiz_hint',
                          onAdStarted: () => events.add('started'),
                          onAdFinished: () => events.add('finished'),
                          onRewardEarned: (_) => events.add('reward'),
                        )
                      : const SizedBox(),
                ),
              ),
            ),
          );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byType(RewardedAdButton));
      await tester.pump();
    }

    testWidgets('reports start, reward and end', (tester) async {
      await pumpButton(tester);
      expect(events, ['started']);
      await ads.earnReward();
      await ads.close();
      expect(events, ['started', 'reward', 'finished']);
    });

    testWidgets('a button that is gone still delivers', (tester) async {
      await pumpButton(tester);
      showButton.value = false;
      await tester.pump();
      expect(find.byType(RewardedAdButton), findsNothing);
      await ads.earnReward();
      await ads.close();
      expect(events, ['started', 'reward', 'finished']);
    });

    testWidgets('a page that was left gets no reward', (tester) async {
      await pumpButton(tester);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await ads.earnReward();
      expect(events, ['started']);
    });

    testWidgets('an ad that fails to show ends as well', (tester) async {
      await pumpButton(tester);
      await ads.failToShow();
      expect(events, ['started', 'finished']);
    });
  });

  test('premiumLabelKey maps every placement', () {
    expect(RewardedAdButton.premiumLabelKey('quiz_hint'), 'premium_hint');
    expect(RewardedAdButton.premiumLabelKey('quiz_extra_life'),
        'premium_extra_life');
    expect(RewardedAdButton.premiumLabelKey('quiz_double_score'),
        'premium_double_score');
    expect(RewardedAdButton.premiumLabelKey('achievement_hint'),
        'premium_achievement_hint');
    expect(RewardedAdButton.premiumLabelKey('fun_fact'), 'premium_fun_fact');
    expect(RewardedAdButton.premiumLabelKey('x'), 'premium_reward');
  });
}
