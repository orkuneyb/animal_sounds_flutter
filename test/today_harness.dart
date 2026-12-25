import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/services/purchase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';

/// Opens the app on a page that stands for the map.
Future<void> openApp(
  WidgetTester tester, {
  String language = 'en-US',
  double width = 360,
  double height = 720,
  double textScale = 1,
  bool? adsRemoved = false,
  PurchaseStore? store,
  Map<String, Object>? saved,
}) =>
    pumpPage(tester, const Scaffold(body: Text('map')),
        language: language,
        width: width,
        height: height,
        textScale: textScale,
        adsRemoved: adsRemoved,
        store: store,
        saved: saved);

NavigatorState navigatorOf(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator).first);

/// Opens the Today page as the map does. Ends with the first frame that shows
/// it: before that one, Flutter lays the page out unseen for its heroes.
Future<void> openToday(WidgetTester tester) async {
  navigatorOf(tester)
      .push(MaterialPageRoute<void>(builder: (_) => const TodayPage()));
  await tester.pump();
  await tester.pump();
}

/// Opens the Today page and waits until it stands.
Future<void> visitToday(WidgetTester tester) async {
  await openToday(tester);
  await tester.pumpAndSettle();
}

/// Goes back to the map.
Future<void> leaveToday(WidgetTester tester) async {
  navigatorOf(tester).pop();
  await tester.pumpAndSettle();
  expect(find.byType(TodayPage), findsNothing);
}

/// The list of the Today page.
ScrollPosition todayList(WidgetTester tester) => tester
    .state<ScrollableState>(find
        .descendant(
            of: find.byType(TodayPage), matching: find.byType(Scrollable))
        .first)
    .position;
