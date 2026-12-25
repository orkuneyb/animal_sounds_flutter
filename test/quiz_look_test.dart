import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'quiz_harness.dart';

void main() {
  for (final language in ['en-US', 'ar-SA']) {
    testWidgets('the bar of the quiz fills from the start in $language',
        (tester) async {
      final h = await QuizHarness.pump(tester, language: language);
      final track = tester.getRect(find.byKey(const ValueKey('quiz track')));
      final filled = tester.getRect(find.byKey(const ValueKey('quiz filled')));
      expect(track.width, greaterThan(300), reason: 'as wide as the page');
      expect(filled.width, moreOrLessEquals(track.width / 5, epsilon: 1));
      language == 'ar-SA'
          ? expect(filled.right, moreOrLessEquals(track.right, epsilon: .5))
          : expect(filled.left, moreOrLessEquals(track.left, epsilon: .5));
      await h.close();
    });
  }

  for (final (language, share) in [
    ('en-US', '40%'),
    ('tr-TR', '%40'),
    ('ar-SA', '40٪'),
  ]) {
    testWidgets('the result writes its share one way in $language',
        (tester) async {
      final h = await QuizHarness.pump(tester, language: language);
      await h.finishQuiz(right: 2);
      expect(find.text(share), findsOneWidget);
      expect(
        find.text('quiz_result.success_rate'.tr(namedArgs: {'percent': '40'})),
        findsOneWidget,
      );
      await h.close();
    });
  }
}
