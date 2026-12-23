import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/pages/animal_sound_page.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/daily_discovery_page.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/daily_provider.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/sound_library.dart';
import 'package:animal_sounds_flutter/utils/shared_preferences/sp_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fake_ads.dart';
import 'audio_fakes.dart';
import 'layout_harness.dart' show loadAppFonts;

/// Sounds on the animal, compare and daily pages: when they start, how loud
/// they are, and that they end with the page.
void main() {
  late FakeAudio audio;
  late FakeAds ads;

  // Without them the pages overflow, unless another test loaded them first.
  setUpAll(loadAppFonts);

  Animal animal(String name) =>
      AnimalRepository.animals.firstWhere((animal) => animal.name == name);

  void prepare({Map<String, Object> saved = const {}}) {
    SharedPreferences.setMockInitialValues(saved);
    audio = FakeAudio.install();
    ads = FakeAds.install();
  }

  tearDown(() {
    AdService().resetEntitlementForTesting();
    SoundLibrary.setForTest(null);
    ads.remove();
  });

  Future<void> open(WidgetTester tester, Widget page) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(411, 1400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => FavoritesProvider()),
          ChangeNotifierProvider(create: (_) => UsageStatsProvider()),
          ChangeNotifierProvider(create: (_) => AchievementProvider()),
          ChangeNotifierProvider(create: (_) => DailyProvider()),
          ChangeNotifierProvider(create: (_) => DiscoveryProvider()),
          ChangeNotifierProvider(create: (_) => ChallengeProvider()),
        ],
        child: MaterialApp(home: page),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(audio.playing, isEmpty);
    expect(tester.takeException(), isNull);
  }

  group('animal page', () {
    testWidgets('plays at once, at the chosen volume, and ends with the page',
        (tester) async {
      prepare(saved: {SPConstants.animalSoundLevel: 0.4});
      await open(tester, AnimalSoundPage(animal: animal('lion')));
      expect(audio.playing, ['lion.mp3']);
      expect(audio.volume, 0.4);
      await close(tester);
    });

    testWidgets('goes silent in the background', (tester) async {
      prepare();
      await open(tester, AnimalSoundPage(animal: animal('lion')));
      changeAppState(tester, AppLifecycleState.paused);
      await tester.pump();
      expect(audio.playing, isEmpty);
      changeAppState(tester, AppLifecycleState.resumed);
      await tester.pump();
      expect(audio.started, ['lion.mp3'], reason: 'no ad was shown');
      await close(tester);
    });

    testWidgets('says when the sound is movement and not a voice',
        (tester) async {
      prepare();
      SoundLibrary.setForTest({'lion', 'butterfly'});
      await open(tester, AnimalSoundPage(animal: animal('butterfly')));
      expect(find.text('movement_sound'), findsOneWidget);
      expect(audio.playing, ['butterfly.mp3']);
      await close(tester);

      await open(tester, AnimalSoundPage(animal: animal('lion')));
      expect(find.text('movement_sound'), findsNothing);
      await close(tester);

      // Without a sound there is nothing to explain yet.
      await open(tester, AnimalSoundPage(animal: animal('ant')));
      expect(find.text('movement_sound'), findsNothing);
      expect(find.text('sound_coming_soon'), findsOneWidget);
      await close(tester);
    });

    Future<int> openWithAd(WidgetTester tester) async {
      prepare(saved: {SPConstants.soundPlayCount: 14});
      await AdService().createInterstitialAd();
      final ad = ads.interstitials.single;
      await ads.loaded(ad);
      await open(tester, AnimalSoundPage(animal: animal('lion')));
      expect(ads.shown, [ad]);
      return ad;
    }

    testWidgets('waits for the full-screen ad to close', (tester) async {
      final ad = await openWithAd(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(audio.started, isEmpty);
      // A tap in the moment before the ad covers the page.
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pump();
      expect(audio.started, isEmpty);

      await ads.dismissed(ad);
      await tester.pump();
      expect(audio.playing, ['lion.mp3']);
      await close(tester);
    });

    testWidgets('waits until the app is in front again after the ad',
        (tester) async {
      final ad = await openWithAd(tester);
      changeAppState(tester, AppLifecycleState.paused);
      await ads.dismissed(ad);
      await tester.pump();
      expect(audio.started, isEmpty);
      changeAppState(tester, AppLifecycleState.resumed);
      await tester.pump();
      expect(audio.started, ['lion.mp3']);
      await close(tester);
    });
  });

  group('compare page', () {
    Future<void> choose(WidgetTester tester, String name) async {
      await tester.tap(find.text('compare_select').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }

    Future<void> playBoth(WidgetTester tester) async {
      prepare(saved: {SPConstants.animalSoundLevel: 0.5});
      await open(tester, const ComparePage());
      await choose(tester, 'lion');
      await choose(tester, 'elephant');
      await tester.tap(find.text('compare_play_both'));
      await tester.pump();
      await tester.pump();
      expect(audio.playing, ['lion.mp3']);
      expect(audio.volume, 0.5);
    }

    testWidgets('plays each sound to its end', (tester) async {
      await playBoth(tester);
      await tester.pump(const Duration(seconds: 4));
      expect(audio.playing, ['lion.mp3'], reason: 'not cut after 1.5 s');
      audio.finish();
      await tester.pump();
      await tester.pump();
      expect(audio.playing, ['elephant.mp3']);
      audio.finish();
      await tester.pump();
      await tester.pump();
      expect(find.text('compare_play_both'), findsOneWidget);
      await close(tester);
    });

    testWidgets('cuts a very long sound after six seconds', (tester) async {
      await playBoth(tester);
      await tester.pump(const Duration(milliseconds: 6100));
      await tester.pump();
      expect(audio.playing, ['elephant.mp3']);
      await tester.pump(const Duration(milliseconds: 6100));
      await tester.pump();
      expect(audio.playing, isEmpty);
      expect(find.text('compare_play_both'), findsOneWidget);
      await close(tester);
    });

    testWidgets('leaving stops the first and never starts the second',
        (tester) async {
      await playBoth(tester);
      await close(tester);
      await tester.pump(const Duration(seconds: 10));
      expect(audio.started, ['lion.mp3']);
    });

    testWidgets('swapping the animals stops the playing', (tester) async {
      await playBoth(tester);
      await tester.tap(find.byIcon(Icons.swap_horiz_rounded));
      await tester.pump();
      await tester.pump();
      expect(audio.playing, isEmpty);
      expect(find.text('compare_play_both'), findsOneWidget);
      await close(tester);
    });
  });

  group('daily page', () {
    testWidgets('the sound and the read-aloud fact stop each other',
        (tester) async {
      prepare(saved: {SPConstants.animalSoundLevel: 0.2});
      await open(tester, const DailyDiscoveryPage());
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.text('play_sound'));
      await tester.pump();
      await tester.pump();
      expect(audio.playing, hasLength(1));
      expect(audio.volume, 0.2);

      await tester.tap(find.byTooltip('listen_fact'));
      await tester.pump();
      await tester.pump();
      expect(audio.playing, isEmpty);
      expect(audio.spoken, hasLength(1));
      expect(audio.spokenIn, ['en'], reason: 'the language of the app');
      expect(find.byIcon(Icons.stop_circle_rounded), findsOneWidget);

      final stops = audio.speechStops;
      await tester.tap(find.text('play_sound'));
      await tester.pump();
      await tester.pump();
      expect(audio.speechStops, stops + 1);
      expect(audio.playing, hasLength(1));
      expect(find.byIcon(Icons.stop_circle_rounded), findsNothing);
      await close(tester);
    });

    testWidgets('speech stops in the background', (tester) async {
      prepare();
      await open(tester, const DailyDiscoveryPage());
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byTooltip('listen_fact'));
      await tester.pump();
      final stops = audio.speechStops;
      changeAppState(tester, AppLifecycleState.paused);
      await tester.pump();
      expect(audio.speechStops, stops + 1);
      changeAppState(tester, AppLifecycleState.resumed);
      await tester.pump();
      expect(find.byIcon(Icons.stop_circle_rounded), findsNothing);
      await close(tester);
    });
  });
}
