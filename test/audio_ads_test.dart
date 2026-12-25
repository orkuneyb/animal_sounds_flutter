import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/sound_stopper.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fake_ads.dart';

/// How often ads are requested, and that every one is given back.
void main() {
  late FakeAds sdk;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sdk = FakeAds.install();
  });

  tearDown(() {
    AdService().resetEntitlementForTesting();
    sdk.remove();
  });

  test('one interstitial is requested, however often a page asks', () async {
    final ads = AdService();
    await Future.wait([ads.createInterstitialAd(), ads.createInterstitialAd()]);
    await ads.createInterstitialAd();
    expect(sdk.interstitials, hasLength(1), reason: 'still loading');

    await sdk.loaded(sdk.interstitials.last);
    expect(ads.isInterstitialAdReady, isTrue);
    for (var visit = 0; visit < 15; visit++) {
      await ads.createInterstitialAd();
    }
    expect(sdk.interstitials, hasLength(1), reason: 'already loaded');
  });

  test('a failed interstitial can be requested again', () async {
    final ads = AdService();
    await ads.createInterstitialAd();
    await sdk.failedToLoad(sdk.interstitials.last);
    expect(ads.isInterstitialAdReady, isFalse);
    await ads.createInterstitialAd();
    expect(sdk.interstitials, hasLength(2));
  });

  test('a request that throws does not block the next one', () async {
    final ads = AdService();
    sdk.broken = true;
    await expectLater(ads.createInterstitialAd(), throwsA(anything));
    await expectLater(ads.loadRewardedAd(), throwsA(anything));
    sdk.broken = false;
    await ads.createInterstitialAd();
    await ads.loadRewardedAd();
    expect(sdk.interstitials, hasLength(1));
    expect(sdk.rewarded, hasLength(1));
  });

  test('a shown interstitial is disposed and no other one requested',
      () async {
    final ads = AdService();
    await ads.createInterstitialAd();
    final shown = sdk.interstitials.last;
    await sdk.loaded(shown);

    var closed = 0;
    var silenced = 0;
    void silence() => silenced++;
    SoundStopper.add(silence);
    addTearDown(() => SoundStopper.remove(silence));

    ads.showInterstitialAd(onAdClosed: () => closed++);
    expect(silenced, 1, reason: 'nothing may play under the ad');
    expect(ads.isInterstitialAdReady, isFalse, reason: 'it is used up');
    expect(closed, 0);
    await sdk.dismissed(shown);
    expect(closed, 1);
    expect(sdk.disposed, [shown]);
    expect(sdk.interstitials, hasLength(1));
  });

  test('an interstitial that cannot be shown still lets the app go on',
      () async {
    final ads = AdService();
    await ads.createInterstitialAd();
    final broken = sdk.interstitials.last;
    await sdk.loaded(broken);
    var closed = 0;
    ads.showInterstitialAd(onAdClosed: () => closed++);
    await sdk.failedToShow(broken);
    expect(closed, 1);
    expect(sdk.disposed, [broken]);
    expect(sdk.interstitials, hasLength(1));
  });

  test('an ad that is gone when it is shown still lets the app go on',
      () async {
    final ads = AdService();
    await ads.createInterstitialAd();
    await sdk.loaded(sdk.interstitials.last);
    await ads.loadRewardedAd();
    await sdk.loaded(sdk.rewarded.last);
    sdk.gone = true;

    var closed = 0;
    ads.showInterstitialAd(onAdClosed: () => closed++);
    await pumpEventQueue();
    expect(closed, 1);

    var notReady = 0;
    ads.showRewardedAd(
      onReward: (_) => fail('nothing was watched'),
      onAdNotReady: () => notReady++,
    );
    await pumpEventQueue();
    expect(notReady, 1);
    expect(sdk.interstitials, hasLength(1));
    expect(sdk.rewarded, hasLength(2));
  });

  // Closing twice would take the child back two pages.
  test('an ad that reports its failure twice ends only once', () async {
    final ads = AdService();
    await ads.createInterstitialAd();
    final interstitial = sdk.interstitials.last;
    await sdk.loaded(interstitial);
    await ads.loadRewardedAd();
    final rewarded = sdk.rewarded.last;
    await sdk.loaded(rewarded);
    sdk.gone = true;

    var closed = 0, notReady = 0;
    ads.showInterstitialAd(onAdClosed: () => closed++);
    await sdk.failedToShow(interstitial);
    await pumpEventQueue();
    expect(closed, 1);

    ads.showRewardedAd(
      onReward: (_) => fail('nothing was watched'),
      onAdNotReady: () => notReady++,
    );
    await sdk.failedToShow(rewarded);
    await pumpEventQueue();
    expect(notReady, 1);
  });

  for (final (name, load) in [
    ('interstitial', () => AdService().createInterstitialAd()),
    ('rewarded', () => AdService().loadRewardedAd()),
  ]) {
    test('the first $name waits until ads are set up for children', () async {
      await load();
      final setUp = sdk.requests
          .indexWhere((call) => call.contains('updateRequestConfiguration'));
      final asked = sdk.requests.indexWhere((call) => call.startsWith('load'));
      expect(setUp, isNonNegative, reason: '${sdk.requests}');
      expect(asked, greaterThan(setUp), reason: '${sdk.requests}');
    });
  }

  test('an ad kept for over an hour is replaced, not shown', () async {
    var now = DateTime(2026, 1, 1, 12);
    final ads = AdService()..clock = () => now;
    await ads.createInterstitialAd();
    final old = sdk.interstitials.last;
    await sdk.loaded(old);

    now = now.add(const Duration(minutes: 61));
    expect(ads.isInterstitialAdReady, isFalse);
    var closed = 0;
    ads.showInterstitialAd(onAdClosed: () => closed++);
    expect(closed, 1);
    expect(sdk.shown, isEmpty);

    await ads.createInterstitialAd();
    expect(sdk.disposed, [old]);
    expect(sdk.interstitials, hasLength(2));
  });

  test('one rewarded ad is requested until it is used', () async {
    final ads = AdService();
    await Future.wait([ads.loadRewardedAd(), ads.loadRewardedAd()]);
    final first = sdk.rewarded.single;
    await sdk.loaded(first);
    await ads.loadRewardedAd();
    expect(sdk.rewarded, hasLength(1));

    var dismissed = 0;
    ads.showRewardedAd(onReward: (_) {}, onAdDismissed: () => dismissed++);
    expect(ads.isRewardedAdReady, isFalse);
    await sdk.dismissed(first);
    expect(dismissed, 1);
    expect(sdk.disposed, [first]);
    expect(sdk.rewarded, hasLength(2));
  });

  testWidgets('a failed rewarded ad is retried once at a time',
      (tester) async {
    final ads = AdService();
    await ads.loadRewardedAd();
    await sdk.failedToLoad(sdk.rewarded.last);
    // Pages opened during the wait ask as well.
    await ads.loadRewardedAd();
    expect(sdk.rewarded, hasLength(2));
    await sdk.loaded(sdk.rewarded.last);
    await tester.pump(const Duration(seconds: 10));
    expect(sdk.rewarded, hasLength(2), reason: 'the retry found one loaded');
  });

  test('no request goes out once ads are removed', () async {
    final ads = AdService()..adsRemovedDecision = () async => true;
    await ads.createInterstitialAd();
    await ads.loadRewardedAd();
    expect(sdk.interstitials, isEmpty);
    expect(sdk.rewarded, isEmpty);
  });
}
