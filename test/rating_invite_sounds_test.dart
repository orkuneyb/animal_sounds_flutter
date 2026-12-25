import 'dart:convert';

import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/providers/progress_wiring.dart';
import 'package:animal_sounds_flutter/providers/quiz_provider.dart';
import 'package:animal_sounds_flutter/providers/rating_invite_provider.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/widgets/rating_invite_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fake_ads.dart';
import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'rating_invite_ads.dart';
import 'today_harness.dart';

/// The invitation for a child who only listens: real stages, then the Today
/// page.
void main() {
  late FakeAudio audio;
  late FakeAds ads;

  final card = find.byType(RatingInviteCard);

  setUpAll(loadAppFonts);

  setUp(() {
    audio = FakeAudio.install();
    ads = FakeAds.install();
  });

  tearDown(() {
    AdService().resetEntitlementForTesting();
    ads.remove();
  });

  /// Opens the app on a day on which the invitation is due.
  Future<void> openHome(WidgetTester tester) async {
    await openApp(tester, saved: usedApp);
    final context = tester.element(find.text('map'));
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
    final animals = AnimalRepository.animals;
    navigatorOf(tester).push(MaterialPageRoute<void>(
        builder: (_) => StagePage(animal: animals.first, animals: animals)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(StagePage), findsOneWidget);
  }

  Future<void> goBack(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> listen(WidgetTester tester, int times) async {
    for (var i = 0; i < times; i++) {
      final before = audio.started.length;
      await openAnimal(tester);
      expect(audio.started, hasLength(before + 1));
      await goBack(tester);
    }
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

  testWidgets('comes after the fifth sound', (tester) async {
    await openHome(tester);
    await listen(tester, 4);
    await visitToday(tester);
    expect(card, findsNothing);
    expect(await timesShown(), 0);
    await leaveToday(tester);

    await listen(tester, 1);
    await visitToday(tester);
    expect(card.hitTestable(), findsOneWidget);
    expect(await timesShown(), 1);
    await close(tester);
  });

  testWidgets('sounds reached by swiping count, too', (tester) async {
    await openHome(tester);
    await openAnimal(tester);
    for (var i = 0; i < 4; i++) {
      await tester.fling(find.byType(StagePage), const Offset(-200, 0), 1000);
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(audio.started.toSet(), hasLength(5));
    await goBack(tester);
    await visitToday(tester);
    expect(card, findsOneWidget);
    await close(tester);
  });

  /// Shows a full-screen ad, as on the way out of a home.
  Future<void> showAd(WidgetTester tester) async {
    await AdService().createInterstitialAd();
    await ads.loaded(ads.interstitials.last);
    AdService().showInterstitialAd();
    await tester.pump();
    final ad = ads.shown.single;
    await ads.covers(ad);
    await ads.dismissed(ad);
    await tester.pump();
    expect(AdService().fullScreenAdShown, isTrue);
  }

  testWidgets('does not come after a full-screen ad', (tester) async {
    await openHome(tester);
    await listen(tester, 4);
    await showAd(tester);
    await listen(tester, 6);
    await visitToday(tester);
    expect(card, findsNothing);
    expect(await timesShown(), 0);
    await close(tester);
  });

  testWidgets('an ad takes it away', (tester) async {
    await openHome(tester);
    await listen(tester, 5);
    await visitToday(tester);
    expect(card, findsOneWidget);
    await leaveToday(tester);

    await showAd(tester);
    await listen(tester, 1);
    await visitToday(tester);
    expect(card, findsNothing);
    await close(tester);
  });
}
