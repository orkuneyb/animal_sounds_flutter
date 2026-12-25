import 'package:flutter/foundation.dart';

/// The numbers AdMob knows the places for ads by.
class AdUnits {
  const AdUnits._({
    required this.banner,
    required this.interstitial,
    required this.rewarded,
  });

  final String banner;
  final String interstitial;
  final String rewarded;

  /// Of this app, "Animal Sounds" in AdMob.
  static const AdUnits own = AdUnits._(
    banner: 'ca-app-pub-2856437880287416/7483594187',
    interstitial: 'ca-app-pub-2856437880287416/4857430848',
    rewarded: 'ca-app-pub-2856437880287416/7546758304',
  );

  /// Google's own for trying out: a tap on their ads harms nobody. See
  /// developers.google.com/admob/android/test-ads.
  static const AdUnits samples = AdUnits._(
    banner: 'ca-app-pub-3940256099942544/6300978111',
    interstitial: 'ca-app-pub-3940256099942544/1033173712',
    rewarded: 'ca-app-pub-3940256099942544/5224354917',
  );

  /// A debug build shows the samples, and so does a release build made with
  /// `--dart-define=sample_ads=true` to be tried out on a phone.
  static const AdUnits current =
      kDebugMode || bool.fromEnvironment('sample_ads') ? samples : own;
}
