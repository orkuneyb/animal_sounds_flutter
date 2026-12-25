/// The numbers AdMob knows the places for ads by, those of "Animal Sounds".
/// They stand in every build: Google's sample units stay empty in this app.
abstract final class AdUnits {
  static const String banner = 'ca-app-pub-2856437880287416/7483594187';
  static const String interstitial = 'ca-app-pub-2856437880287416/4857430848';
  static const String rewarded = 'ca-app-pub-2856437880287416/7546758304';
}

/// Phones that get test ads, separated by commas. A tap on a real ad of our
/// own could cost the AdMob account, so a build to be tried out on a phone is
/// made with `--dart-define=test_phones=...`. The number of a phone is in its
/// log ("setTestDeviceIds") after the first request for an ad, which it may
/// make in airplane mode. An emulator always gets test ads.
const String testPhones = String.fromEnvironment('test_phones');
