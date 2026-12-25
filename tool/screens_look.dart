import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/app_pages.dart';
import '../test/system_bar_harness.dart';
import 'screens_kit.dart';

/// Every page of the app, upright, sideways and on a tablet, with a grey box
/// where a banner is. See screens_kit.dart:
///
///     flutter test tool/screens_look.dart --dart-define=language=ar-SA
///
/// One page only: --name "FavoritesPage ". The pictures land in
/// build/screens-look.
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

  for (final page in appPages) {
    final name = '${page().runtimeType}';
    for (final MapEntry(key: size, value: screen) in screens.entries) {
      testWidgets('$name $size', (tester) async {
        installBanners();
        await takeScreen(
          tester,
          name,
          page(),
          language: language,
          width: screen.width,
          height: screen.height,
          pixelRatio: size == 'tablet' ? 1 : 2,
          top: size == 'low' ? 0 : 24,
          ads: true,
          file: 'build/screens-look/$language/$name-$size.png',
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(minutes: 1));
      });
    }
  }
}
