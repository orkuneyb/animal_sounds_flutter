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

  /// The Google Play page of the app [package].
  static String storePageUrl(String package) =>
      'https://play.google.com/store/apps/details?id=$package';

  /// Opens the store page in the Play Store app, or in the browser where
  /// there is none. The Play Console then shows the visit under [campaign].
  static Future<bool> openStorePage(
    String package, {
    required String campaign,
  }) async {
    final referrer = Uri.encodeQueryComponent(
        'utm_source=animalsounds&utm_medium=app&utm_campaign=$campaign');
    return await open('market://details?id=$package&referrer=$referrer') ||
        await open('${storePageUrl(package)}&referrer=$referrer');
  }
}
