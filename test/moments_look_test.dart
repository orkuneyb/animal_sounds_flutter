import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'fakes/fake_phone.dart';
import 'layout_harness.dart';
import 'look.dart';
import 'moments.dart';
import 'quiz_harness.dart' show FakeAds;

/// Answers, results and windows are as easy to read and to press as the pages
/// they belong to, on every screen.
void main() {
  setUpAll(loadAppFonts);
  setUp(() {
    FakeAudio.install();
    FakeAds.install();
    FakePhone.install();
  });
  tearDown(() => AdService().resetEntitlementForTesting());

  for (final moment in moments) {
    for (final (language, screen, textScale) in const [
      ('de-DE', Size(320, 568), 1.0),
      ('ru-RU', Size(411, 915), 1.3),
      ('ar-SA', Size(740, 360), 1.0),
      ('tr-TR', Size(800, 1280), 1.0),
      // Half of a small phone, next to another app.
      ('es-ES', Size(360, 300), 1.3),
    ]) {
      testWidgets('${moment.name} in $language on $screen', (tester) async {
        await pumpPage(tester, moment.page(),
            language: language,
            width: screen.width,
            height: screen.height,
            devicePixelRatio: 1,
            textScale: textScale,
            adsRemoved: !moment.ads,
            saved: moment.saved,
            store: moment.store?.call());
        await moment.reach(tester);
        final gone = [
          for (final text in tester.widgetList<Text>(find.byType(Text)))
            if (text.style?.decoration == TextDecoration.lineThrough)
              text.data!,
          // The answers of the parent gate, while it waits.
          for (final button
              in tester.widgetList<OutlinedButton>(find.byType(OutlinedButton)))
            if (!button.enabled) ...[
              for (final text in tester.widgetList<Text>(find.descendant(
                  of: find.byWidget(button), matching: find.byType(Text))))
                text.data!,
            ],
        ];
        expect(flaws(tester, gone: gone), isEmpty);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(minutes: 1));
      });
    }
  }
}
