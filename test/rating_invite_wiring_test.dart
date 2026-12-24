import 'dart:io';

import 'package:animal_sounds_flutter/models/quiz_score.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/coloring_provider.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/providers/progress_wiring.dart';
import 'package:animal_sounds_flutter/providers/quiz_provider.dart';
import 'package:animal_sounds_flutter/providers/rating_invite_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// The codec of the ads channel is not exported.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fake_ads.dart';

/// What leads to the invitation, and what keeps it away, in the real app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('finished things lead to an invitation', () {
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    late Directory folder;
    late RatingInviteProvider invite;
    late QuizProvider quiz;
    late GameProvider game;
    late ColoringProvider coloring;

    setUp(() async {
      folder = Directory.systemTemp.createTempSync('rating_invite_test');
      messenger.setMockMethodCallHandler(paths, (_) async => folder.path);
      SharedPreferences.setMockInitialValues({'stats_app_opens': 5});
      invite = RatingInviteProvider();
      quiz = QuizProvider();
      game = GameProvider();
      coloring = ColoringProvider();
      wireProgress(
        achievements: AchievementProvider(),
        challenges: ChallengeProvider(),
        favorites: FavoritesProvider(),
        discovery: DiscoveryProvider(),
        quiz: quiz,
        game: game,
        coloring: coloring,
        ratingInvite: invite,
      );
      await pumpEventQueue();
    });

    tearDown(() {
      messenger.setMockMethodCallHandler(paths, null);
      folder.deleteSync(recursive: true);
    });

    bool invited() {
      invite.pageAppears(RatingInvitePlace.animalsTab);
      return invite.isOpenAt(RatingInvitePlace.animalsTab);
    }

    test('nothing finished', () => expect(invited(), isFalse));

    test('a quiz, also without a right answer', () async {
      await quiz.saveScore(QuizScore(
          correctAnswers: 0, totalQuestions: 5, dateTime: DateTime(2027)));
      expect(invited(), isTrue);
    });

    test('a game of guessing sounds, but not a single right answer', () async {
      game.startGame();
      final right = game.currentOptions.indexOf(game.correctAnimal!);
      expect(game.checkAnswer(right), isTrue);
      expect(invited(), isFalse);

      expect(game.checkAnswer(right == 0 ? 1 : 0), isFalse);
      expect(invited(), isTrue);
    });

    test('a saved painting', () async {
      expect(await coloring.savePainting(Uint8List(1), 'lion'), isNotNull);
      expect(invited(), isTrue);
    });
  });

  group('a full-screen ad is noticed', () {
    late FakeAds sdk;

    setUp(() => sdk = FakeAds.install());
    tearDown(() {
      AdService().resetEntitlementForTesting();
      sdk.remove();
    });

    /// The native side reports that the ad now fills the screen.
    Future<void> covers(int id) => messenger.handlePlatformMessage(
          'plugins.flutter.io/google_mobile_ads',
          StandardMethodCodec(AdMessageCodec()).encodeMethodCall(MethodCall(
              'onAdEvent',
              {'adId': id, 'eventName': 'onAdShowedFullScreenContent'})),
          (_) {},
        );

    test('between two pages', () async {
      final ads = AdService();
      await ads.createInterstitialAd();
      final id = sdk.interstitials.single;
      await sdk.loaded(id);
      expect(ads.fullScreenAdShown, isFalse);
      ads.showInterstitialAd();
      await covers(id);
      expect(ads.fullScreenAdShown, isTrue);
    });

    test('with a reward', () async {
      final ads = AdService();
      await ads.loadRewardedAd();
      final id = sdk.rewarded.single;
      await sdk.loaded(id);
      ads.showRewardedAd(onReward: (_) {});
      await covers(id);
      expect(ads.fullScreenAdShown, isTrue);
    });

    test('but not one that could not be shown', () async {
      final ads = AdService();
      await ads.createInterstitialAd();
      final id = sdk.interstitials.single;
      await sdk.loaded(id);
      ads.showInterstitialAd();
      await sdk.failedToShow(id);
      expect(ads.fullScreenAdShown, isFalse);
    });
  });

  group('the source', () {
    final sources = {
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          file.uri.pathSegments.last: file.readAsStringSync(),
    };

    test('opens the store only from behind the parent gate', () {
      final users = [
        for (final MapEntry(key: name, value: text) in sources.entries)
          if (text.contains('.openStorePage(')) name,
      ];
      expect(
          users,
          unorderedEquals([
            'more_apps_card.dart',
            'parent_dashboard_page.dart',
            'rating_invite_card.dart',
          ]));
    });

    test('does not use Google\'s review card', () {
      expect(File('pubspec.yaml').readAsStringSync(),
          isNot(contains('in_app_review')));
      for (final MapEntry(key: name, value: text) in sources.entries) {
        expect(text, isNot(contains('requestReview')), reason: name);
      }
    });
  });
}
