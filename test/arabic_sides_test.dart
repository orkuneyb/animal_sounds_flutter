import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/pages/weekly_challenge_page.dart';
import 'package:animal_sounds_flutter/widgets/comparison_bar_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// Arabic is read from the right: what starts on the left elsewhere has to
/// start on the right there.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  for (final language in ['en-US', 'ar-SA']) {
    final arabic = language == 'ar-SA';

    testWidgets('the way back from the quiz stands at the start in $language',
        (tester) async {
      await pumpPage(tester, const QuizStartPage(),
          language: language, width: 360);
      final x = tester
          .getCenter(find.byIcon(Icons.arrow_back_ios_new_rounded))
          .dx;
      expect(arabic ? 360 - x : x, lessThan(80));
      await close(tester);
    });

    testWidgets('the bar of a challenge fills from the start in $language',
        (tester) async {
      await pumpPage(tester, const WeeklyChallengePage(),
          language: language, width: 360);
      final filled = find.byWidgetPredicate((widget) =>
          widget is FractionallySizedBox && widget.widthFactor != null);
      expect(filled, findsWidgets);
      final side = tester
          .widget<FractionallySizedBox>(filled.first)
          .alignment
          .resolve(arabic ? TextDirection.rtl : TextDirection.ltr);
      expect(side, arabic ? Alignment.centerRight : Alignment.centerLeft);
      await close(tester);
    });

    testWidgets('each bar of a comparison grows towards its value in $language',
        (tester) async {
      const first = Color(0xFF112233), second = Color(0xFF445566);
      await pumpPage(
        tester,
        const Scaffold(
          body: ComparisonBarWidget(
            leftLabel: '190 kg',
            rightLabel: '6000 kg',
            leftValue: 190,
            rightValue: 6000,
            leftColor: first,
            rightColor: second,
          ),
        ),
        language: language,
        width: 360,
      );
      Rect bar(Color color) => tester.getRect(find.byWidgetPredicate((widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration! as BoxDecoration).color?.withValues(alpha: 1) ==
              color));
      double x(String value) => tester.getCenter(find.text(value)).dx;
      double away(double from, double to) => (from - to).abs();

      expect(bar(second).width, greaterThan(bar(first).width * 10));
      expect(away(bar(second).center.dx, x('6000 kg')),
          lessThan(away(bar(second).center.dx, x('190 kg'))));
      expect(away(bar(first).center.dx, x('190 kg')),
          lessThan(away(bar(first).center.dx, x('6000 kg'))));
      expect(x('190 kg') > x('6000 kg'), arabic);
      await close(tester);
    });
  }
}
