import 'dart:async';

import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fake_ads.dart';
import 'fakes/fake_purchase_store.dart';

void main() {
  const adsChannel = MethodChannel('plugins.flutter.io/google_mobile_ads');

  tearDown(() {
    AdService().resetEntitlementForTesting();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(adsChannel, null);
  });

  testWidgets('renders nothing and never talks to the ads SDK when ads are removed',
      (tester) async {
    final sdkCalls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(adsChannel, (call) async {
      sdkCalls.add(call.method);
      return null;
    });

    SharedPreferences.setMockInitialValues({'ads_removed': true});
    final provider =
        PurchaseProvider(prefs: await SharedPreferences.getInstance());

    await tester.pumpWidget(
      ChangeNotifierProvider<PurchaseProvider>.value(
        value: provider,
        child: const MaterialApp(home: Scaffold(body: BannerAdWidget())),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(AdWidget), findsNothing);
    expect(sdkCalls, isEmpty, reason: 'no ad request may leave the app');
    expect(tester.takeException(), isNull);
  });

  group('a banner that does not arrive', () {
    late FakeAds ads;
    late FakePurchaseStore store;
    late PurchaseProvider purchases;
    final navigator = GlobalKey<NavigatorState>();

    setUp(() {
      ads = FakeAds.install();
      store = FakePurchaseStore();
      // The Android side of the view that shows a loaded banner. It stays
      // after the test: a banner still on the page says goodbye over it.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform_views,
        (call) async => switch (call.method) {
          'create' => 0,
          'resize' => call.arguments,
          _ => null,
        },
      );
    });

    tearDown(() async {
      ads.remove();
      await store.close();
    });

    Future<void> pumpBanner(WidgetTester tester, {Widget? home}) async {
      SharedPreferences.setMockInitialValues({'ads_removed': false});
      purchases = PurchaseProvider(
        store: store,
        prefs: await SharedPreferences.getInstance(),
        restoreSettleDelay: Duration.zero,
      );
      await tester.pumpWidget(
        ChangeNotifierProvider<PurchaseProvider>.value(
          value: purchases,
          child: MaterialApp(
            navigatorKey: navigator,
            home: home ?? const Scaffold(body: BannerAdWidget()),
          ),
        ),
      );
      await tester.pump();
      expect(ads.banners, hasLength(1));
    }

    Future<void> fail(WidgetTester tester) async {
      await ads.failedToLoad(ads.banners.last);
      await tester.pump();
    }

    Future<void> succeed(WidgetTester tester) async {
      await ads.loaded(ads.banners.last);
      await tester.pump();
    }

    testWidgets('has a counterpart that loads at once and shows',
        (tester) async {
      await pumpBanner(tester);
      expect(find.byType(AdWidget), findsNothing);

      await succeed(tester);
      expect(find.byType(AdWidget), findsOneWidget);

      await tester.pump(const Duration(hours: 1));
      expect(ads.banners, hasLength(1), reason: 'AdMob refreshes it');
    });

    testWidgets('is asked for again after 30, 60 and 120 seconds only',
        (tester) async {
      await pumpBanner(tester);

      var asked = 1;
      for (final seconds in [30, 60, 120]) {
        await fail(tester);
        await tester.pump(Duration(seconds: seconds - 1));
        expect(ads.banners, hasLength(asked), reason: 'too early');
        await tester.pump(const Duration(seconds: 1));
        expect(ads.banners, hasLength(++asked), reason: '$seconds s');
      }

      await fail(tester);
      await tester.pump(const Duration(hours: 1));
      expect(ads.banners, hasLength(4));
      expect(ads.disposed, ads.banners);
    });

    testWidgets('shows once a later attempt brings it', (tester) async {
      await pumpBanner(tester);
      await fail(tester);
      expect(tester.getSize(find.byType(BannerAdWidget)), Size.zero);

      await tester.pump(const Duration(seconds: 30));
      await succeed(tester);
      expect(find.byType(AdWidget), findsOneWidget);

      await tester.pump(const Duration(hours: 1));
      expect(ads.banners, hasLength(2));
    });

    testWidgets('keeps its reserved space while it is waited for',
        (tester) async {
      await pumpBanner(
        tester,
        home: const Scaffold(
          body: Column(children: [BannerAdWidget(reserveSpace: true)]),
        ),
      );
      double height() => tester.getSize(find.byType(BannerAdWidget)).height;
      expect(height(), 50);

      await fail(tester);
      expect(height(), 50);

      await tester.pump(const Duration(seconds: 30));
      await succeed(tester);
      expect(height(), 50);
    });

    testWidgets('stays on show when only its refresh fails', (tester) async {
      await pumpBanner(tester);
      await succeed(tester);

      await fail(tester);
      await tester.pump(const Duration(hours: 1));

      expect(find.byType(AdWidget), findsOneWidget);
      expect(ads.disposed, isEmpty);
      expect(ads.banners, hasLength(1));
    });

    testWidgets('is forgotten when the page is closed', (tester) async {
      await pumpBanner(tester);
      await fail(tester);

      // The test fails by itself if a timer is still running at its end.
      await tester.pumpWidget(const SizedBox());
      expect(ads.banners, hasLength(1));
    });

    testWidgets('is not asked for again once ads are removed', (tester) async {
      await pumpBanner(tester);
      unawaited(purchases.initialize());
      await tester.pump(const Duration(milliseconds: 10));
      await fail(tester);

      store.emit([ownedPurchase(status: PurchaseStatus.purchased)]);
      await tester.pump();
      expect(purchases.adsRemoved, isTrue);

      await tester.pump(const Duration(hours: 1));
      expect(ads.banners, hasLength(1));
    });

    testWidgets('waits while another page covers it', (tester) async {
      await pumpBanner(tester);
      await fail(tester);
      unawaited(navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Scaffold()),
      ));
      await tester.pumpAndSettle();

      await tester.pump(const Duration(hours: 1));
      expect(ads.banners, hasLength(1));

      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(ads.banners, hasLength(2));
    });

    testWidgets('waits while another tab is open', (tester) async {
      final tab = ValueNotifier(0);
      addTearDown(tab.dispose);
      // Like the main page, which keeps every tab alive.
      await pumpBanner(
        tester,
        home: ValueListenableBuilder(
          valueListenable: tab,
          builder: (_, index, _) => Scaffold(
            body: IndexedStack(
              index: index,
              children: const [BannerAdWidget(), SizedBox()],
            ),
          ),
        ),
      );
      await fail(tester);
      tab.value = 1;
      await tester.pump();

      await tester.pump(const Duration(hours: 1));
      expect(ads.banners, hasLength(1));

      tab.value = 0;
      await tester.pump();
      await tester.pump();
      expect(ads.banners, hasLength(2));
    });

    testWidgets('waits while the app is in the background', (tester) async {
      await pumpBanner(tester);
      await fail(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      await tester.pump(const Duration(hours: 1));
      expect(ads.banners, hasLength(1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(ads.banners, hasLength(2));
    });
  });
}
