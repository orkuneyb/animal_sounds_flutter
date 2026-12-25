import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_pages.dart';
import 'audio_fakes.dart';
import 'layout_harness.dart';

/// Every page in every language, on a small phone, the same one turned, a
/// tablet and a turned tablet: nothing runs out of its box, nothing throws.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);

  const screens = [Size(360, 640), Size(640, 360), Size(800, 1280), Size(1280, 800)];

  Future<Set<String>> problemsOf(
    WidgetTester tester,
    Widget Function() page, {
    required List<String> languages,
    required List<Size> screens,
    required double systemBar,
  }) async {
    final problems = <String>{};
    for (final language in languages) {
      for (final screen in screens) {
        for (final adsRemoved in [true, false]) {
          await pumpPage(tester, page(),
              language: language,
              width: screen.width,
              height: screen.height,
              systemBar: systemBar,
              devicePixelRatio: 1,
              adsRemoved: adsRemoved);
          await scrollThrough(tester);
          for (Object? e = tester.takeException();
              e != null;
              e = tester.takeException()) {
            problems.add('$language ${screen.width.round()}x'
                '${screen.height.round()}: ${'$e'.split('\n').first}');
          }
        }
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    return problems;
  }

  for (final page in appPages) {
    testWidgets('${page().runtimeType} holds on every screen', (tester) async {
      expect(
        await problemsOf(tester, page,
            languages: languages, screens: screens, systemBar: 48),
        isEmpty,
      );
    });

    // Android lets a window be as low as 220.
    testWidgets('${page().runtimeType} holds next to another app',
        (tester) async {
      expect(
        await problemsOf(tester, page,
            languages: ['de-DE'],
            screens: const [
              Size(360, 220), Size(360, 260), Size(360, 320), Size(411, 400), //
              Size(640, 220),
            ],
            systemBar: 0),
        isEmpty,
      );
    });
  }
}
