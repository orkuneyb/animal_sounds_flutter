import 'dart:io';

import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/ad_units.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

void main() {
  group('AdService.childDirectedConfiguration', () {
    test('asks for ads for children with every request', () {
      expect(
        AdService.childDirectedConfiguration.ageRestrictedTreatment,
        AgeRestrictedTreatment.child,
      );
    });

    test('limits ad content to the G rating', () {
      expect(
        AdService.childDirectedConfiguration.maxAdContentRating,
        MaxAdContentRating.g,
      );
    });
  });
  // The unit of another app shows ads just as well, but they are counted there.
  test('every unit belongs to this app', () {
    const publisher = 'ca-app-pub-2856437880287416';
    expect(AdUnits.own.banner, '$publisher/7483594187');
    expect(AdUnits.own.interstitial, '$publisher/4857430848');
    expect(AdUnits.own.rewarded, '$publisher/7546758304');
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('$publisher~1011182034'),
    );
  });

  // A tap on an ad of our own while we try the app out could cost the account.
  test('a build for trying out shows the sample ads of Google', () {
    // A test is a debug build.
    expect(AdUnits.current, AdUnits.samples);
    for (final unit in [
      AdUnits.samples.banner,
      AdUnits.samples.interstitial,
      AdUnits.samples.rewarded,
    ]) {
      expect(unit, startsWith('ca-app-pub-3940256099942544/'));
    }
  });

  test('an ad with a reward is asked for by the pages that offer one', () {
    final asking = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            file.readAsStringSync().contains('loadRewardedAd()'))
          file.uri.pathSegments.last,
    ];
    expect(asking, unorderedEquals([
      'achievements_page.dart', 'quiz_page.dart', //
      'rewarded_ad_button.dart', 'ad_service.dart',
    ]));
  });

  group('ads disabled', () {
    tearDown(() => AdService().resetEntitlementForTesting());

    test('ensureAdsEnabled is false and loads return without platform calls', () async {
      final ads = AdService()
        ..adsDisabled = true
        ..adsRemovedDecision = () async => true;
      expect(await ads.ensureAdsEnabled(), isFalse);
      // Reaching MobileAds here would throw MissingPluginException.
      await expectLater(ads.createInterstitialAd(), completes);
      await expectLater(ads.loadRewardedAd(), completes);
    });

    test('showInterstitialAd calls onAdClosed immediately when disabled', () {
      var closed = false;
      (AdService()..adsDisabled = true).showInterstitialAd(onAdClosed: () => closed = true);
      expect(closed, isTrue);
    });

    test('showRewardedAd calls onAdNotReady when disabled', () {
      var notReady = false;
      (AdService()..adsDisabled = true).showRewardedAd(
        onReward: (_) => fail('no reward without an ad'),
        onAdNotReady: () => notReady = true,
      );
      expect(notReady, isTrue);
    });
  });
}
