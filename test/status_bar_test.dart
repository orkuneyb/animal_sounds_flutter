import 'dart:io';

import 'package:animal_sounds_flutter/utils/status_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_pages.dart';
import 'audio_fakes.dart';
import 'layout_harness.dart';

/// Flutter takes a transparent app bar for a dark one and turns the clock and
/// the battery white, which nobody can read on our light pages.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('a page without an app bar does not keep white icons',
      (tester) async {
    Future<Brightness?> iconsOn(Widget page) async {
      await tester.pumpWidget(MaterialApp(
        builder: withDarkStatusBar,
        home: page,
      ));
      await tester.pumpAndSettle();
      return SystemChrome.latestStyle?.statusBarIconBrightness;
    }

    expect(
      await iconsOn(Scaffold(appBar: AppBar(backgroundColor: Colors.black))),
      Brightness.light,
    );
    expect(await iconsOn(const Scaffold()), Brightness.dark);
  });

  for (final build in appPages) {
    final page = build();
    testWidgets('the status bar can be read on ${page.runtimeType}',
        (tester) async {
      FakeAudio.install();
      await pumpPage(tester, page, language: 'tr-TR', width: 411);
      // A page that asks for nothing gets it from withDarkStatusBar.
      for (final asks in tester.widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byType(AnnotatedRegion<SystemUiOverlayStyle>))) {
        expect(asks.value.statusBarIconBrightness, Brightness.dark);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
  }

  test('the app gives it to every page', () {
    expect(File('lib/main.dart').readAsStringSync(),
        contains('builder: withDarkStatusBar'));
  });
}
