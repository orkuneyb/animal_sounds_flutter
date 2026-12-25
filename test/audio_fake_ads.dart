import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// The codec of the ads channel is not exported.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';

/// Stands in for the native ads SDK: counts requests and reports events.
class FakeAds {
  FakeAds._();

  static final MethodChannel _channel = MethodChannel(
    'plugins.flutter.io/google_mobile_ads',
    StandardMethodCodec(AdMessageCodec()),
  );

  /// Ids of the ads requested, shown and disposed, in order.
  final List<int> interstitials = [];
  final List<int> rewarded = [];
  final List<int> banners = [];
  final List<int> shown = [];
  final List<int> disposed = [];

  /// Every call that asks for an ad or sets the SDK up, in order.
  final List<String> requests = [];

  /// Makes every load call throw.
  bool broken = false;

  /// Makes every show call throw, as when the native ad is gone.
  bool gone = false;

  static TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  static FakeAds install() {
    final ads = FakeAds._();
    _messenger.setMockMethodCallHandler(_channel, ads._onCall);
    return ads;
  }

  void remove() => _messenger.setMockMethodCallHandler(_channel, null);

  Future<Object?> _onCall(MethodCall call) async {
    int id() => (call.arguments as Map)['adId'] as int;
    if (call.method.startsWith('load') || call.method.startsWith('MobileAds#')) {
      requests.add(call.method);
    }
    switch (call.method) {
      case 'MobileAds#initialize':
        return InitializationStatus({});
      case 'loadInterstitialAd':
        if (broken) throw PlatformException(code: 'broken');
        interstitials.add(id());
      case 'loadRewardedAd':
        if (broken) throw PlatformException(code: 'broken');
        rewarded.add(id());
      case 'loadBannerAd':
        banners.add(id());
      case 'showAdWithoutView':
        if (gone) throw PlatformException(code: 'AdShowError');
        shown.add(id());
      case 'disposeAd':
        disposed.add(id());
    }
    return null;
  }

  Future<void> loaded(int id) => _event(id, 'onAdLoaded');

  Future<void> dismissed(int id) => _event(id, 'onAdDismissedFullScreenContent');

  Future<void> failedToLoad(int id) => _event(id, 'onAdFailedToLoad', {
        'loadAdError': LoadAdError(3, 'test', 'no fill', null),
      });

  Future<void> failedToShow(int id) =>
      _event(id, 'onFailedToShowFullScreenContent', {
        'error': AdError(1, 'test', 'expired'),
      });

  Future<void> _event(
    int id,
    String name, [
    Map<String, Object?> more = const {},
  ]) async {
    await _messenger.handlePlatformMessage(
      _channel.name,
      _channel.codec.encodeMethodCall(
        MethodCall('onAdEvent', {'adId': id, 'eventName': name, ...more}),
      ),
      (_) {},
    );
    // Lets the requests that follow an event go out.
    for (var i = 0; i < 20; i++) {
      await Future<void>.value();
    }
  }
}
