import 'package:animal_sounds_flutter/services/ad_breaks.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fake_ads.dart';
import 'rating_invite_ads.dart';

/// When the full-screen ad comes: after enough animals or games, never soon
/// after another one, and only at the breaks the pages offer.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeAds sdk;
  late DateTime now;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    sdk = FakeAds.install();
    now = DateTime(2027, 1, 1, 12);
    AdService().clock = () => now;
  });
  tearDown(() {
    AdService().resetEntitlementForTesting();
    sdk.remove();
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  /// The app opens; its first minutes are over unless [fresh].
  Future<AdBreaks> open({bool fresh = false}) async {
    final breaks = AdBreaks(clock: () => now);
    await settle();
    if (!fresh) now = now.add(const Duration(minutes: 10));
    return breaks;
  }

  Future<void> showAnimals(AdBreaks breaks, int count) async {
    for (var i = 0; i < count; i++) {
      breaks.animalShown();
    }
    await settle();
  }

  Future<void> loadLast() => sdk.loaded(sdk.interstitials.last);

  /// Offers a break; the ad that comes is watched and closed.
  Future<bool> adAt(AdBreaks breaks) async {
    final before = sdk.shown.length;
    var goesOn = 0;
    breaks.take(then: () => goesOn++);
    await settle();
    final came = sdk.shown.length > before;
    if (came) {
      expect(goesOn, 0, reason: 'nothing may start under the ad');
      await sdk.covers(sdk.shown.last);
      await sdk.dismissed(sdk.shown.last);
      await settle();
    }
    expect(goesOn, 1);
    return came;
  }

  test('nine animals bring no ad, the tenth does, then it starts again',
      () async {
    final breaks = await open();
    await showAnimals(breaks, 9);
    await loadLast();
    expect(await adAt(breaks), isFalse);
    await showAnimals(breaks, 1);
    expect(await adAt(breaks), isTrue);

    now = now.add(const Duration(hours: 1));
    expect(await adAt(breaks), isFalse);
    await showAnimals(breaks, 9);
    await loadLast();
    expect(await adAt(breaks), isFalse);
    await showAnimals(breaks, 1);
    expect(await adAt(breaks), isTrue);
  });

  test('two games bring an ad, which is asked for after the first', () async {
    final breaks = await open();
    expect(sdk.interstitials, isEmpty);
    breaks.gameFinished();
    await settle();
    expect(sdk.interstitials, hasLength(1));
    await loadLast();
    expect(await adAt(breaks), isFalse);
    breaks.gameFinished();
    expect(await adAt(breaks), isTrue);
  });

  test('an ad is asked for only when one may soon be due', () async {
    final breaks = await open();
    await showAnimals(breaks, 6);
    expect(sdk.interstitials, isEmpty);
    await showAnimals(breaks, 1);
    expect(sdk.interstitials, hasLength(1));
    await loadLast();
    await showAnimals(breaks, 3);
    expect(await adAt(breaks), isTrue);
    expect(sdk.interstitials, hasLength(1), reason: 'the next one is far off');
  });

  // Many visits are shorter than the wait: an ad asked for at their start
  // would be thrown away unseen, visit after visit.
  test('a short visit asks for no ad, however much was counted before',
      () async {
    await showAnimals(await open(), 6);
    for (var visit = 0; visit < 5; visit++) {
      final breaks = await open(fresh: true);
      now = now.add(const Duration(minutes: 1, seconds: 59));
      await showAnimals(breaks, 4);
      breaks.gameFinished();
      expect(await adAt(breaks), isFalse);
    }
    expect(sdk.interstitials, isEmpty);
  });

  test('in the last minute of the wait it is asked for', () async {
    await showAnimals(await open(), 6);
    final breaks = await open(fresh: true);
    now = now.add(const Duration(minutes: 1, seconds: 59));
    await showAnimals(breaks, 4);
    expect(sdk.interstitials, isEmpty);
    now = now.add(const Duration(seconds: 1));
    expect(await adAt(breaks), isFalse);
    expect(sdk.interstitials, hasLength(1));
    await loadLast();
    now = now.add(const Duration(minutes: 1));
    expect(await adAt(breaks), isTrue);
  });

  group('three minutes lie between', () {
    test('the start of the app and the first ad', () async {
      await showAnimals(await open(), 10);
      final again = await open(fresh: true);
      now = now.add(const Duration(minutes: 2, seconds: 30));
      await showAnimals(again, 1);
      await loadLast();
      now = now.add(const Duration(seconds: 29));
      expect(await adAt(again), isFalse);
      now = now.add(const Duration(seconds: 1));
      expect(await adAt(again), isTrue);
    });

    test('two full-screen ads', () async {
      final breaks = await open();
      await showAnimals(breaks, 10);
      await loadLast();
      expect(await adAt(breaks), isTrue);

      await showAnimals(breaks, 9);
      now = now.add(const Duration(minutes: 2, seconds: 30));
      await showAnimals(breaks, 1);
      await loadLast();
      now = now.add(const Duration(seconds: 29));
      expect(await adAt(breaks), isFalse);
      now = now.add(const Duration(seconds: 1));
      expect(await adAt(breaks), isTrue);
    });

    test('an ad with a reward and the next one', () async {
      final breaks = await open();
      await showAnimals(breaks, 10);
      await loadLast();
      await AdService().loadRewardedAd();
      await sdk.loaded(sdk.rewarded.last);
      AdService().showRewardedAd(onReward: (_) {});
      await sdk.covers(sdk.shown.last);

      now = now.add(const Duration(minutes: 2, seconds: 59));
      expect(await adAt(breaks), isFalse);
      now = now.add(const Duration(seconds: 1));
      expect(await adAt(breaks), isTrue);
    });
  });

  test('a clock turned back neither stops the ads nor lets two come at once',
      () async {
    final breaks = await open();
    await showAnimals(breaks, 10);
    await loadLast();
    expect(await adAt(breaks), isTrue);

    now = now.subtract(const Duration(days: 30));
    await showAnimals(breaks, 10);
    await loadLast();
    expect(await adAt(breaks), isTrue);
    await showAnimals(breaks, 10);
    await loadLast();
    expect(await adAt(breaks), isFalse);
  });

  test('without a loaded ad the child goes on and the next break tries again',
      () async {
    final breaks = await open();
    await showAnimals(breaks, 10);
    await sdk.failedToLoad(sdk.interstitials.last);
    expect(await adAt(breaks), isFalse);
    expect(sdk.interstitials, hasLength(2), reason: 'asked for again');
    await loadLast();
    expect(await adAt(breaks), isTrue);
  });

  test('an ad that cannot be shown keeps the count', () async {
    final breaks = await open();
    await showAnimals(breaks, 10);
    await loadLast();
    var goesOn = 0;
    breaks.take(then: () => goesOn++);
    await settle();
    await sdk.failedToShow(sdk.shown.last);
    expect(goesOn, 1);

    breaks.take();
    await settle();
    await loadLast();
    expect(await adAt(breaks), isTrue);
  });

  test('a second tap while the ad opens starts nothing below it', () async {
    final breaks = await open();
    await showAnimals(breaks, 10);
    await loadLast();
    var goesOn = 0;
    breaks.take(then: () => goesOn++);
    expect(breaks.adOpens, isTrue);
    breaks.take(then: () => goesOn++);
    await settle();
    expect(goesOn, 0);
    await sdk.covers(sdk.shown.single);
    await sdk.dismissed(sdk.shown.single);
    expect(goesOn, 1);
    expect(breaks.adOpens, isFalse);
  });

  test('an ad that never reports back does not lock the app', () async {
    final breaks = await open();
    await showAnimals(breaks, 10);
    await loadLast();
    breaks.take();
    now = now.add(const Duration(seconds: 5));
    expect(breaks.adOpens, isFalse);
    var goesOn = 0;
    breaks.take(then: () => goesOn++);
    expect(goesOn, 1);
  });

  test('a request that throws does not reach the child', () async {
    sdk.broken = true;
    final breaks = await open();
    await showAnimals(breaks, 10);
    expect(await adAt(breaks), isFalse);
  });

  test('what was counted survives a new start', () async {
    await showAnimals(await open(), 6);
    final breaks = await open();
    await showAnimals(breaks, 4);
    await loadLast();
    expect(await adAt(breaks), isTrue);
    expect(await adAt(await open()), isFalse, reason: 'also the new count');
  });

  test('animals shown before the saved count was read are added to it',
      () async {
    await showAnimals(await open(), 8);
    final breaks = AdBreaks(clock: () => now)
      ..animalShown()
      ..animalShown();
    await settle();
    now = now.add(const Duration(minutes: 3));
    breaks.take();
    await settle();
    await loadLast();
    expect(await adAt(breaks), isTrue);
  });

  test('a saved count that cannot be read counts as none', () async {
    SharedPreferences.setMockInitialValues({'ad_breaks': '{"animals": "x"'});
    final breaks = await open();
    await showAnimals(breaks, 6);
    expect(sdk.interstitials, isEmpty);
  });

  group('on the page of all animals', () {
    /// So many sounds, one every two seconds, of a few animals in turn.
    Future<void> hear(AdBreaks breaks, int count) async {
      for (var i = 0; i < count; i++) {
        breaks.soundStarted(i % 4);
        now = now.add(const Duration(seconds: 2));
      }
      await settle();
    }

    /// The end of a round is shown; an ad comes behind it if one waits.
    Future<bool> endRound(AdBreaks breaks) async {
      expect(breaks.roundOver, isTrue);
      breaks.roundEnded();
      expect(breaks.roundOver, isFalse, reason: 'the next one begins');
      return breaks.adWaits && await adAt(breaks);
    }

    test('fourteen sounds end no round, the fifteenth does', () async {
      final breaks = await open();
      await hear(breaks, 14);
      await loadLast();
      expect(breaks.roundOver, isFalse);
      await hear(breaks, 1);
      expect(await endRound(breaks), isTrue);
      now = now.add(const Duration(hours: 1));
      expect(breaks.roundOver, isFalse);
      await hear(breaks, 15);
      expect(breaks.roundOver, isTrue);
    });

    test('not before three minutes are over', () async {
      final breaks = await open(fresh: true);
      await hear(breaks, 40);
      now = now.add(const Duration(minutes: 1, seconds: 39));
      breaks.soundStarted(9);
      await settle();
      expect(breaks.roundOver, isFalse);
      now = now.add(const Duration(seconds: 1));
      expect(breaks.roundOver, isTrue);
    });

    test('a finger that drums on one card makes one sound', () async {
      final breaks = await open();
      for (var i = 0; i < 60; i++) {
        breaks.soundStarted(3);
        now = now.add(const Duration(milliseconds: 300));
      }
      await hear(breaks, 13);
      expect(breaks.roundOver, isFalse, reason: 'one and thirteen');
      await hear(breaks, 1);
      expect(breaks.roundOver, isTrue);
    });

    // It belongs to the play and not to the ad.
    test('a round ends without an ad, too, and the ad stays due', () async {
      final breaks = await open();
      await hear(breaks, 15);
      await sdk.failedToLoad(sdk.interstitials.last);
      expect(await endRound(breaks), isFalse);
      expect(sdk.shown, isEmpty);
      await hear(breaks, 1);
      await loadLast();
      expect(await adAt(breaks), isTrue, reason: 'at the next door');
    });

    test('rounds without ads are three minutes apart as well', () async {
      AdService().adsDisabled = true;
      final breaks = await open();
      await hear(breaks, 15);
      expect(await endRound(breaks), isFalse);
      await hear(breaks, 60);
      expect(breaks.roundOver, isFalse, reason: 'two minutes later');
      now = now.add(const Duration(minutes: 1));
      expect(breaks.roundOver, isTrue);
      expect(sdk.requests, isEmpty, reason: 'ads were removed');
    });

    test('the other breaks share its count and its three minutes', () async {
      final breaks = await open();
      await hear(breaks, 10);
      await loadLast();
      expect(breaks.roundOver, isFalse);
      expect(await adAt(breaks), isTrue, reason: 'ten sounds and a door');
      await hear(breaks, 14);
      now = now.add(const Duration(minutes: 3));
      expect(breaks.roundOver, isFalse, reason: 'the ad began a new round');
      await hear(breaks, 1);
      expect(breaks.roundOver, isTrue);
      await loadLast();
      expect(await endRound(breaks), isTrue);
    });

    test('one constant takes the ad away, and the end of a round with it', () {
      expect(AdBreaks.rounds, AdBreaks.roundAds);
    });
  });

  test('a painting counts like a game', () async {
    final breaks = await open();
    breaks.gameFinished();
    await settle();
    await loadLast();
    expect(await adAt(breaks), isFalse);
    breaks.paintingFinished();
    expect(await adAt(breaks), isTrue);
  });

  test('with ads removed nothing is asked for and nothing is counted',
      () async {
    AdService().adsDisabled = true;
    final breaks = await open();
    await showAnimals(breaks, 30);
    breaks
      ..gameFinished()
      ..gameFinished();
    expect(await adAt(breaks), isFalse);
    expect(sdk.requests, isEmpty);

    // A refund brings the ads back.
    AdService().adsDisabled = false;
    await showAnimals(breaks, 6);
    expect(sdk.interstitials, isEmpty);
  });
}
