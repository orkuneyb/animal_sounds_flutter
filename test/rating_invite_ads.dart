import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// The codec of the ads channel is not exported.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';

import 'audio_fake_ads.dart';

extension FullScreenAds on FakeAds {
  /// The native side reports that the ad now fills the screen.
  Future<void> covers(int id) => TestDefaultBinaryMessengerBinding
      .instance.defaultBinaryMessenger
      .handlePlatformMessage(
        'plugins.flutter.io/google_mobile_ads',
        StandardMethodCodec(AdMessageCodec()).encodeMethodCall(MethodCall(
            'onAdEvent',
            {'adId': id, 'eventName': 'onAdShowedFullScreenContent'})),
        (_) {},
      );
}
