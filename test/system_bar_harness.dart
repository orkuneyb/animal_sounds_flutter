import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// The codec of the ads channel is not exported.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';

/// Every banner a page asks for arrives at once or, with [hold], when the
/// function returned is called.
Future<void> Function() installBanners({bool hold = false}) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final ads = MethodChannel(
    'plugins.flutter.io/google_mobile_ads',
    StandardMethodCodec(AdMessageCodec()),
  );
  final waiting = <Object?>[];
  Future<void> deliver() async {
    for (final id in [...waiting]) {
      waiting.remove(id);
      final loaded =
          MethodCall('onAdEvent', {'adId': id, 'eventName': 'onAdLoaded'});
      await messenger.handlePlatformMessage(
          ads.name, ads.codec.encodeMethodCall(loaded), (_) {});
    }
  }

  messenger.setMockMethodCallHandler(ads, (call) async {
    if (call.method == 'MobileAds#initialize') return InitializationStatus({});
    if (call.method == 'loadBannerAd') {
      waiting.add((call.arguments as Map)['adId']);
      if (!hold) Future.microtask(deliver);
    }
    return null;
  });
  // The Android side of the view that shows the banner.
  messenger.setMockMethodCallHandler(
    SystemChannels.platform_views,
    (call) async => switch (call.method) {
      'create' => 0,
      'resize' => call.arguments,
      _ => null,
    },
  );
  return deliver;
}

/// Scrolls every vertical list under [root] to its very end.
Future<void> scrollToEnd(WidgetTester tester, Finder root) async {
  final lists = find.descendant(of: root, matching: find.byType(Scrollable));
  // A long list learns its true length only on the way.
  for (var moved = true; moved;) {
    moved = false;
    for (final list in tester.stateList<ScrollableState>(lists)) {
      final position = list.position;
      if (position.axis != Axis.vertical || position.extentAfter < 0.5) {
        continue;
      }
      position.jumpTo(position.maxScrollExtent);
      moved = true;
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The lowest edge of what can be read or tapped under [root], and of the
/// cards in its lists.
double lowestEdge(Finder root) {
  var lowest = 0.0;
  void visit(Element element, {required bool inList}) {
    final widget = element.widget;
    final counts = widget is RichText ||
        widget is DecoratedBox && inList ||
        widget is GestureDetector && widget.onTap != null ||
        widget is InkResponse && widget.onTap != null;
    final box = element.renderObject;
    if (counts && box is RenderBox && box.hasSize && !box.size.isEmpty) {
      final rect = MatrixUtils.transformRect(
          box.getTransformTo(null), Offset.zero & box.size);
      if (rect.bottom > lowest) lowest = rect.bottom;
    }
    element.debugVisitOnstageChildren((child) =>
        visit(child, inList: inList || widget is Scrollable));
  }

  for (final element in root.evaluate()) {
    visit(element, inList: false);
  }
  return lowest;
}
