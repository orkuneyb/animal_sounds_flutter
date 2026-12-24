import 'dart:convert';

import 'package:animal_sounds_flutter/pages/animal_sound_page.dart';
import 'package:animal_sounds_flutter/pages/main_navigation_page.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/providers/progress_wiring.dart';
import 'package:animal_sounds_flutter/providers/quiz_provider.dart';
import 'package:animal_sounds_flutter/providers/rating_invite_provider.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/utils/shared_preferences/sp_constants.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:animal_sounds_flutter/widgets/rating_invite_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fake_ads.dart';
import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'rating_invite_ads.dart';

/// The invitation for a child who only listens: real sound pages, opened from
/// the animals tab as a child does.
void main() {
  late FakeAudio audio;
  late FakeAds ads;

  final card = find.byType(RatingInviteCard);
  final animals = find.descendant(
      of: find.byType(SliverGrid), matching: find.byType(Pressable));

  setUpAll(loadAppFonts);

  setUp(() {
    audio = FakeAudio.install();
    ads = FakeAds.install();
  });

  tearDown(() {
    AdService().resetEntitlementForTesting();
    ads.remove();
  });

  /// Opens the app on a day on which the invitation is due, after [visits]
  /// sound pages since the last full-screen ad.
  Future<void> openHome(WidgetTester tester, {int visits = 0}) async {
    await pumpPage(tester, const MainNavigationPage(),
        language: 'en-US',
        width: 360,
        adsRemoved: false,
        saved: {...usedApp, SPConstants.soundPlayCount: visits});
    final context = tester.element(find.byType(MainNavigationPage));
    wireProgress(
      achievements: context.read<AchievementProvider>(),
      challenges: context.read<ChallengeProvider>(),
      favorites: context.read<FavoritesProvider>(),
      discovery: context.read<DiscoveryProvider>(),
      quiz: QuizProvider(),
      game: GameProvider(),
      usageStats: context.read<UsageStatsProvider>(),
      ratingInvite: context.read<RatingInviteProvider>(),
    );
  }

  Future<void> openAnimal(WidgetTester tester) async {
    await tester.tap(animals.hitTestable().first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AnimalSoundPage), findsOneWidget);
  }

  /// Ends with the first frame in which the animals can be seen again.
  Future<void> goBack(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump();
  }

  Future<void> listen(WidgetTester tester, int times) async {
    for (var i = 0; i < times; i++) {
      final before = audio.started.length;
      await openAnimal(tester);
      expect(audio.started, hasLength(before + 1));
      await goBack(tester);
      if (i < times - 1) await tester.pump(const Duration(seconds: 1));
    }
  }

  ScrollPosition list(WidgetTester tester) => tester
      .state<ScrollableState>(find
          .ancestor(
              of: find.byType(SliverGrid), matching: find.byType(Scrollable))
          .first)
      .position;

  Future<void> scrollBy(WidgetTester tester, double distance) async {
    await tester.dragFrom(const Offset(180, 500), Offset(0, -distance));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<int> timesShown() async {
    final prefs = await SharedPreferences.getInstance();
    return (jsonDecode(prefs.getString('rating_invite')!)
        as Map<String, dynamic>)['timesShown'] as int;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
  }

  testWidgets('comes with the way back from the fifth sound', (tester) async {
    await openHome(tester);
    await listen(tester, 4);
    await tester.pump(const Duration(seconds: 1));
    expect(card, findsNothing);
    expect(await timesShown(), 0);

    await listen(tester, 1);
    expect(card, findsOneWidget);
    expect(await timesShown(), 1);

    // It was there from the first frame: the page only slides in sideways.
    final before = tester.getTopLeft(animals.first).dy;
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getTopLeft(animals.first).dy, before);
    expect(card.hitTestable(), findsOneWidget);
    await close(tester);
  });

  testWidgets('sounds reached with the arrows count, too', (tester) async {
    await openHome(tester);
    await openAnimal(tester);
    for (var i = 0; i < 4; i++) {
      await tester.fling(
          find.byType(AnimalSoundPage), const Offset(-200, 0), 1000);
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(audio.started.toSet(), hasLength(5));
    await goBack(tester);
    expect(card, findsOneWidget);
    await close(tester);
  });

  testWidgets('a child who scrolled keeps the place, and the invitation waits',
      (tester) async {
    await openHome(tester);
    await scrollBy(tester, 900);
    final place = list(tester).pixels;
    expect(place, greaterThan(500));

    await listen(tester, 6);
    await tester.pump(const Duration(seconds: 1));
    expect(card, findsNothing);
    expect(list(tester).pixels, place);
    expect(await timesShown(), 0);

    // At the top again: not under the finger, but with the next way back.
    await scrollBy(tester, -2000);
    expect(list(tester).pixels, 0);
    expect(card, findsNothing);
    await listen(tester, 1);
    expect(card, findsOneWidget);
    expect(await timesShown(), 1);
    await close(tester);
  });

  /// Opens the 15th sound page, with the full-screen ad before its sound.
  Future<void> openWithAd(WidgetTester tester) async {
    await ads.loaded(ads.interstitials.last);
    await openAnimal(tester);
    final ad = ads.shown.single;
    await ads.covers(ad);
    await ads.dismissed(ad);
    await tester.pump();
    expect(AdService().fullScreenAdShown, isTrue);
  }

  testWidgets('does not come after the ad on the 15th sound page',
      (tester) async {
    await openHome(tester, visits: 10);
    await listen(tester, 4);
    await tester.pump(const Duration(seconds: 1));
    await openWithAd(tester);
    await goBack(tester);
    expect(audio.started, hasLength(5));
    expect(card, findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await listen(tester, 5);
    expect(card, findsNothing);
    expect(await timesShown(), 0);
    await close(tester);
  });

  testWidgets('an ad takes it away without moving the animals',
      (tester) async {
    await openHome(tester, visits: 9);
    await listen(tester, 5);
    await tester.pump(const Duration(seconds: 1));
    expect(card, findsOneWidget);
    await scrollBy(tester, 900);
    final animal = animals.hitTestable().first;
    final before = tester.getTopLeft(animal);

    await openWithAd(tester);
    await goBack(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(RatingInviteCard, skipOffstage: false), findsNothing);
    expect(tester.getTopLeft(animals.hitTestable().first), before);
    await close(tester);
  });
}
