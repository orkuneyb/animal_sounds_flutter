import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/moments.dart';
import '../test/quiz_harness.dart' show FakeAds;
import 'screens_kit.dart';

/// Takes the pictures of test/moments.dart: answers, results and windows.
/// Otherwise like screens_look.dart:
///
///     flutter test tool/screens_moments.dart --dart-define=language=ar-SA
///
/// The pictures land in build/screens-look, too.
void main() {
  const language = String.fromEnvironment('language', defaultValue: 'tr-TR');
  const screens = {
    'small': Size(360, 640),
    'tall': Size(411, 915),
    'low': Size(740, 360),
    'tablet': Size(800, 1280),
  };

  setUpAll(() => loadScreenFonts(language));
  // ignore: invalid_use_of_visible_for_testing_member
  tearDown(() => AdService().resetEntitlementForTesting());

  for (final moment in moments) {
    for (final MapEntry(key: size, value: screen) in screens.entries) {
      testWidgets('${moment.name} $size', (tester) async {
        FakeAds.install();
        await takeScreen(
          tester,
          moment.name,
          moment.page(),
          language: language,
          width: screen.width,
          height: screen.height,
          pixelRatio: size == 'tablet' ? 1 : 2,
          top: size == 'low' ? 0 : 24,
          ads: moment.ads,
          saved: moment.saved,
          store: moment.store?.call(),
          then: () => moment.reach(tester),
          file: 'build/screens-look/$language/${moment.name}-$size.png',
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(minutes: 1));
      });
    }
  }
}
