import 'dart:convert';

import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_pages.dart';
import 'audio_fakes.dart';
import 'fakes/fake_ad_breaks.dart';
import 'layout_harness.dart';
import 'quiz_harness.dart' show FakeAds;

/// What opened, or closed, a page.
class _Doors extends NavigatorObserver {
  final List<String> used = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previous) {
    if (previous != null && route is PageRoute) used.add('a page opened');
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previous) {
    if (route is PageRoute) used.add('the page closed');
  }
}

/// A small child taps the same place again and again. What the first tap did
/// not open must not come up under the finger and open later: neither an ad
/// nor another page.
void main() {
  setUpAll(loadAppFonts);
  tearDown(() => AdService().resetEntitlementForTesting());

  /// Pages for grown-ups, and those that lie behind a parental gate.
  const parents = {
    'AnimalListPage', 'GearPage', 'RemoveAdsPage', 'ParentDashboardPage', //
    'SettingsPage', 'CreditsPage',
  };

  late FakeAds ads;
  late FakeAdBreaks breaks;
  late _Doors doors;

  Future<void> open(WidgetTester tester, Widget page, Size screen,
      {DateTime Function() clock = DateTime.now,
      Map<String, Object>? saved}) async {
    FakeAudio.install();
    ads = FakeAds.install();
    breaks = FakeAdBreaks();
    doors = _Doors();
    await pumpPage(tester, page,
        language: 'tr-TR',
        width: screen.width,
        height: screen.height,
        systemBar: 48,
        adsRemoved: false,
        breaks: breaks,
        clock: clock,
        saved: saved,
        observer: doors);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    AdService().resetEntitlementForTesting();
  }

  /// The middle of everything to tap that is in view.
  List<Offset> places(WidgetTester tester, Size screen) {
    final found = <Offset>{};
    final targets = find.byWidgetPredicate((widget) =>
        widget is GestureDetector &&
            (widget.onTap != null || widget.onTapDown != null) ||
        widget is InkResponse && widget.onTap != null);
    for (final element in targets.evaluate()) {
      final middle = tester.getCenter(find.byWidget(element.widget));
      if (middle.dy < screen.height - 48 &&
          (Offset.zero & screen).contains(middle)) {
        found.add(Offset(middle.dx.roundToDouble(), middle.dy.roundToDouble()));
      }
    }
    return found.toList();
  }

  /// Taps [at] for so long. Null if nothing opened, or at once.
  Future<String?> drum(WidgetTester tester, Offset at, Duration time) async {
    String? opened() => ads.shown.isNotEmpty
        ? 'an ad opened'
        : breaks.offered > 0
            ? 'a break for an ad began'
            : doors.used.firstOrNull;
    const beat = Duration(milliseconds: 430);
    for (var past = Duration.zero; past < time; past += beat) {
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 30));
      if (opened() case final what?) {
        return past == Duration.zero ? null : '$what after $past at $at';
      }
      await tester.pump(beat - const Duration(milliseconds: 30));
    }
    return null;
  }

  for (final build in appPages) {
    final name = '${build().runtimeType}';
    if (parents.contains(name)) continue;
    // The games change by themselves until they are over.
    final long = {'$QuizPage', '$SoundGuessGamePage'}.contains(name);
    for (final screen in const [Size(360, 640), Size(411, 915)]) {
      if (!long && screen.width > 360) continue;
      testWidgets('on $name nothing opens under a drumming finger, $screen',
          (tester) async {
        await open(tester, build(), screen);
        // What comes up at the end of a game may lie anywhere.
        final all = [
          ...places(tester, screen),
          if (long)
            for (var y = .35; y < .90; y += .06)
              Offset(screen.width * .4, screen.height * y),
        ];
        await close(tester);
        expect(all, isNotEmpty);
        final wrong = <String>[];
        // The questions come in another order each time, and are not all as
        // high; a page may have been scrolled before.
        for (final scrolled in long ? const [0.0, 60.0, 140.0] : const [0.0]) {
          for (final at in all) {
            await open(tester, build(), screen);
            if (scrolled > 0) {
              await tester.dragFrom(
                  Offset(8, screen.height * .5), Offset(0, -scrolled));
              await tester.pump(const Duration(milliseconds: 300));
            }
            final what =
                await drum(tester, at, Duration(seconds: long ? 40 : 5));
            if (what != null) wrong.add('$what, scrolled by $scrolled');
            await close(tester);
          }
        }
        expect(wrong, isEmpty);
      });
    }
  }

  testWidgets('what moves up when a card of Today is closed opens nothing',
      (tester) async {
    await open(tester, const TodayPage(), const Size(360, 640), saved: {
      ...usedApp,
      'rating_invite': jsonEncode({'daysOpened': 3, 'closed': true}),
    });
    final close = find.byIcon(Icons.close_rounded);
    if (close.evaluate().isEmpty) fail('no card came');
    await tester.ensureVisible(close);
    await tester.pump(const Duration(milliseconds: 300));
    final at = tester.getCenter(close);
    expect(await drum(tester, at, const Duration(seconds: 5)), isNull);
  });
}
