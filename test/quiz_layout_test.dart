import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart' show brokenWords, languages, textScales;
import 'quiz_harness.dart';

const screens = [Size(320, 568), Size(360, 740), Size(740, 360)];

/// Nothing on the quiz screens may run out of its box and no word may be cut in
/// two, upright or sideways, in any language of the app.
void main() {
  for (final language in languages) {
    testWidgets('start page, quiz and results fit in $language',
        (tester) async {
      final problems = <String>{};
      for (final screen in screens) {
        for (final scale in textScales) {
          var step = 'start';
          final previous = FlutterError.onError;
          FlutterError.onError = (details) {
            final text = details.exceptionAsString();
            if (!text.contains('overflowed')) return previous?.call(details);
            problems.add('$step $screen ${scale}x: ${text.split('\n').first}');
          };

          void look() => problems.addAll([
                for (final word in brokenWords(tester))
                  '$step $screen ${scale}x: $word',
              ]);

          final start = await QuizHarness.pump(tester,
              page: const QuizStartPage(),
              size: screen,
              language: language,
              textScale: scale);
          look();
          await start.close();

          step = 'quiz';
          final h = await QuizHarness.pump(tester,
              page: const QuizPage(),
              size: screen,
              language: language,
              textScale: scale);
          for (var i = 0; i < 5; i++) {
            final wrong = find.text(h.question.options
                .firstWhere((option) => option != h.question.correctAnswer));
            await tester.ensureVisible(wrong);
            await tester.pump(const Duration(milliseconds: 400));
            look();
            await h.answer(right: false);
            await tester.pump(const Duration(seconds: 4));
            await tester.pump(const Duration(milliseconds: 400));
          }
          step = 'results';
          await tester.pump(const Duration(seconds: 1));
          look();
          final reward = find.text('watch_ad_double_score'.tr());
          await tester.ensureVisible(reward);
          await tester.pump(const Duration(milliseconds: 400));
          await tester.tap(reward);
          await tester.pump();
          await h.ads.earnReward();
          await h.ads.close();
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('score_doubled'.tr()), findsOneWidget);
          await h.close();
          FlutterError.onError = previous;
        }
      }
      expect(problems, isEmpty);
    });
  }
}
