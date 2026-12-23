import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/tabs/profile_tab.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:animal_sounds_flutter/widgets/more_apps_card.dart';
import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';
import 'parent_gate_helper.dart';

void main() {
  late List<String> opened;
  late List<(String, Map<String, Object>?)> events;

  /// The start of the addresses that this device can open.
  late List<String> openable;

  setUpAll(loadAppFonts);

  setUp(() {
    opened = [];
    events = [];
    openable = ['market:', 'https:'];
    ExternalLinks.setOpenerForTesting((url) async {
      opened.add(url);
      return openable.any(url.startsWith);
    });
    AnalyticsService()
        .setBackend((name, parameters) async => events.add((name, parameters)));
  });

  tearDown(() {
    ExternalLinks.setOpenerForTesting(null);
    AnalyticsService().setBackend(null);
  });

  Future<void> tapCard(WidgetTester tester, {bool adsRemoved = false}) async {
    await pumpPage(tester, const ParentDashboardPage(),
        language: 'en-US', width: 360, adsRemoved: adsRemoved);
    final name = find.text('animal_match_name'.tr());
    await tester.scrollUntilVisible(name, 300,
        scrollable: find
            .byWidgetPredicate((widget) =>
                widget is Scrollable && widget.axis == Axis.vertical)
            .first);
    await tester.pumpAndSettle();
    await tester.tap(name);
    await tester.pumpAndSettle();
  }

  testWidgets('the card is seen only after the parent gate', (tester) async {
    await pumpPage(tester, const ProfileTab(), language: 'en-US', width: 360);
    expect(find.byType(MoreAppsCard), findsNothing);

    final dashboard = find.text('parent_dashboard'.tr());
    await tester.scrollUntilVisible(dashboard, 300,
        scrollable: find
            .byWidgetPredicate((widget) =>
                widget is Scrollable && widget.axis == Axis.vertical)
            .first);
    await tester.ensureVisible(dashboard);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(dashboard);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ParentGateWidget), findsOneWidget);
    expect(find.byType(MoreAppsCard), findsNothing);

    await passParentGate(tester);
    expect(find.byType(MoreAppsCard), findsOneWidget);
  });

  test('no page but the parent dashboard shows the card', () {
    final users = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          if (file.readAsStringSync().contains('MoreAppsCard('))
            file.uri.pathSegments.last,
    ];
    expect(users, unorderedEquals(['more_apps_card.dart', 'parent_dashboard_page.dart']));
  });

  testWidgets('a tap opens the store page and is counted', (tester) async {
    await tapCard(tester);

    final uri = Uri.parse(opened.single);
    expect(uri.scheme, 'market');
    expect(uri.host, 'details');
    expect(uri.queryParameters['id'], 'com.devork.animalmatch');
    expect(Uri.splitQueryString(uri.queryParameters['referrer']!), {
      'utm_source': 'animalsounds',
      'utm_medium': 'app',
      'utm_campaign': 'parent_dashboard',
    });
    expect(
      events.where((event) => event.$1 == 'more_apps_tapped').single.$2,
      {'app': 'animal_match'},
    );
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('without the Play Store the web page opens', (tester) async {
    openable = ['https:'];
    await tapCard(tester);

    expect(opened, hasLength(2));
    final uri = Uri.parse(opened.last);
    expect(uri.origin + uri.path,
        'https://play.google.com/store/apps/details');
    expect(uri.queryParameters['id'], 'com.devork.animalmatch');
    expect(uri.queryParameters['referrer'], contains('utm_source=animalsounds'));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('if nothing can open it, the address is shown', (tester) async {
    openable = [];
    await tapCard(tester);

    expect(tester.takeException(), isNull);
    expect(
      find.textContaining(
          'https://play.google.com/store/apps/details?id=com.devork.animalmatch'),
      findsOneWidget,
    );
    expect(find.byType(ParentDashboardPage), findsOneWidget);
  });

  testWidgets('the card stays when ads are removed', (tester) async {
    await tapCard(tester, adsRemoved: true);
    expect(opened, hasLength(1));
  });

  for (final language in languages) {
    test('the card has its texts in $language', () {
      final texts = jsonDecode(
              File('assets/translations/$language.json').readAsStringSync())
          as Map<String, dynamic>;
      for (final key in ['more_apps_title', 'animal_match_name', 'animal_match_desc']) {
        expect(texts[key], isNotEmpty, reason: key);
      }
      // The parent must see whose game it is and where the tap leads.
      expect(texts['more_apps_note'],
          allOf(contains('DevOrk'), contains('Google Play')));
    });
  }
}
