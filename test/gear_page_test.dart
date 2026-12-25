import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:animal_sounds_flutter/pages/gear_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/remove_ads_page.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'layout_harness.dart';
import 'parent_gate_helper.dart';

/// What the gear on the map opens: the things for grown-ups.
void main() {
  setUpAll(loadAppFonts);
  setUp(() => PackageInfo.setMockInitialValues(
        appName: 'Animal Sounds',
        packageName: 'com.devork.animalsounds',
        version: '2.0.0',
        buildNumber: '18',
        buildSignature: '',
      ));
  tearDown(() {
    AdService().resetEntitlementForTesting();
    AnalyticsService().setBackend(null);
  });

  Future<void> open(WidgetTester tester,
          {bool adsRemoved = false, String language = 'tr-TR'}) =>
      pumpPage(tester, const GearPage(),
          language: language, width: 360, adsRemoved: adsRemoved);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('the purchase stands first, behind the gate', (tester) async {
    final events = <String>[];
    AnalyticsService()
        .setBackend((name, parameters) async => events.add('$name $parameters'));
    await open(tester);
    final button = find.widgetWithText(FilledButton, 'remove_ads'.tr());
    expect(tester.getRect(button).bottom,
        lessThan(tester.getRect(find.text('parent_dashboard'.tr())).top));
    await tap(tester, button);
    expect(find.byType(ParentGateWidget), findsOneWidget);
    expect(find.byType(RemoveAdsPage), findsNothing);
    expect(events.single, contains('profile_card'));
    await passParentGate(tester);
    await tester.pumpAndSettle();
    expect(find.byType(RemoveAdsPage), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('a family without ads finds its purchase, and no offer',
      (tester) async {
    await open(tester, adsRemoved: true);
    expect(find.text('remove_ads'.tr()), findsNothing);
    expect(find.text('promo_title'.tr()), findsNothing);
    await tap(tester, find.text('ads_removed_thanks'.tr()));
    expect(find.byType(RemoveAdsPage), findsOneWidget);
  });

  testWidgets('the page of the parents opens only after the gate',
      (tester) async {
    await open(tester);
    await tap(tester, find.text('parent_dashboard'.tr()));
    expect(find.byType(ParentGateWidget), findsOneWidget);
    await tap(tester, find.text('cancel'.tr()));
    expect(find.byType(ParentDashboardPage), findsNothing);
    await tap(tester, find.text('parent_dashboard'.tr()));
    await passParentGate(tester);
    await tester.pumpAndSettle();
    expect(find.byType(ParentDashboardPage), findsOneWidget);
  });

  testWidgets('the sources and what is said about the app open at once',
      (tester) async {
    await open(tester);
    await tap(tester, find.text('sound_credits'.tr()));
    expect(find.byType(CreditsPage), findsOneWidget);
    Navigator.pop(tester.element(find.byType(CreditsPage)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('about_app'.tr()));
    expect(find.byType(AboutDialog), findsOneWidget);
    expect(find.text('2.0.0+18'), findsOneWidget);
  });

  testWidgets('it has no banner', (tester) async {
    await open(tester);
    expect(find.byType(BannerAdWidget), findsNothing);
  });

  testFits('the gear page', GearPage.new);
}
