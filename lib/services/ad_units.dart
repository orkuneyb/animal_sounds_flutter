import 'package:flutter/foundation.dart';

/// The numbers AdMob knows the places for ads by, on one platform.
typedef AdUnitIds = ({String banner, String interstitial, String rewarded});

/// The units of "Animal Sounds". They stand in every build: Google's sample
/// units stay empty in this app.
abstract final class AdUnits {
  static const AdUnitIds android = (
    banner: 'ca-app-pub-2856437880287416/7483594187',
    interstitial: 'ca-app-pub-2856437880287416/4857430848',
    rewarded: 'ca-app-pub-2856437880287416/7546758304',
  );

  /// None were made for iOS. As long as this is null the app asks for no ad
  /// there, gives every gift without one and does not sell their removal.
  /// Never put a unit of Android or a sample unit of Google here.
  static const AdUnitIds? ios = null;

  static AdUnitIds? get _here =>
      defaultTargetPlatform == TargetPlatform.iOS ? ios : android;

  /// Whether this platform has places for ads.
  static bool get exist => _here != null;

  static String get banner => _here!.banner;
  static String get interstitial => _here!.interstitial;
  static String get rewarded => _here!.rewarded;
}

/// Phones that get test ads, separated by commas. A tap on a real ad of our
/// own could cost the AdMob account, so a build to be tried out on a phone is
/// made with `--dart-define=test_phones=...`. Google's guide says that a phone
/// writes its number to the log ("setTestDeviceIds") when it first asks for an
/// ad. An emulator always gets test ads.
const String testPhones = String.fromEnvironment('test_phones');
