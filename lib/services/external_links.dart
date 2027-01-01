import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Opens [url] in another app. True if there was an app to open it.
typedef LinkOpener = Future<bool> Function(String url);

/// Pages outside the app. Parent-area only: ask the parent gate first.
/// Never throws.
class ExternalLinks {
  ExternalLinks._();

  /// The address given in the Play Console; both must stay the same.
  static const String privacyPolicyUrl =
      'https://orkuneyuboglu.com/animalsounds/privacy-policy.html';

  /// This app on Google Play.
  static const String appPackage = 'com.devork.animalsounds';

  static const MethodChannel _channel =
      MethodChannel('com.devork.animalsounds/links');

  static LinkOpener? _testOpener;

  @visibleForTesting
  static void setOpenerForTesting(LinkOpener? opener) => _testOpener = opener;

  /// Opens [url] in the browser, or in the app that takes such addresses.
  /// False if nothing could open it.
  static Future<bool> open(String url) async {
    try {
      final opener = _testOpener;
      if (opener != null) return await opener(url);
      return await _channel.invokeMethod<bool>('open', {'url': url}) ?? false;
    } catch (error) {
      debugPrint('Opening $url failed: $error');
      return false;
    }
  }

  /// The numbers of our apps in the App Store, by the name of their Android
  /// package. None is there yet; this is the one place to write them.
  static const Map<String, String> _appStoreIds = {};

  static Map<String, String>? _testIds;

  @visibleForTesting
  static void setAppStoreIdsForTesting(Map<String, String>? ids) =>
      _testIds = ids;

  static String? _appStoreId(String package) =>
      (_testIds ?? _appStoreIds)[package];

  static bool get _isIOS => defaultTargetPlatform == TargetPlatform.iOS;

  /// Whether the store of this phone has a page for the app [package]. Where
  /// it has none, nothing may offer to open or share it.
  static bool hasStorePage(String package) =>
      !_isIOS || _appStoreId(package) != null;

  /// The page of the app [package] in the store of this phone.
  static String storePageUrl(String package) => _isIOS
      ? 'https://apps.apple.com/app/id${_appStoreId(package)}'
      : 'https://play.google.com/store/apps/details?id=$package';

  /// Opens the store page in the Play Store app, or in the browser where
  /// there is none. The Play Console then shows the visit under [campaign].
  /// The App Store takes its own addresses by itself and knows no campaign.
  static Future<bool> openStorePage(
    String package, {
    required String campaign,
  }) async {
    if (!hasStorePage(package)) return false;
    if (_isIOS) return open(storePageUrl(package));
    final referrer = Uri.encodeQueryComponent(
        'utm_source=animalsounds&utm_medium=app&utm_campaign=$campaign');
    return await open('market://details?id=$package&referrer=$referrer') ||
        await open('${storePageUrl(package)}&referrer=$referrer');
  }
}
