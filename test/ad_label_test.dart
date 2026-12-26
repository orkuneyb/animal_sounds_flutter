import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/widgets/after_rest.dart';
import 'package:animal_sounds_flutter/widgets/rewarded_ad_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';
import 'quiz_harness.dart';

/// Nobody is led to an ad without knowing: every button for one shows the sign
/// of a film and says the word, whole, also on the smallest phone. Who removed
/// the ads reads of none.
void main() {
  setUpAll(loadAppFonts);
  tearDown(() => AdService().resetEntitlementForTesting());

  const words = {
    'tr-TR': 'reklam',
    'en-US': ' ad ',
    'de-DE': 'Werbung',
    'es-ES': 'anuncio',
    'pt-BR': 'anúncio',
    'ru-RU': 'реклам',
    'ar-SA': 'إعلان',
    'hi-IN': 'विज्ञापन',
  };

  void look(WidgetTester tester, String language, String placement,
      {required bool ad}) {
    // The hint keeps its place unseen below the results.
    final button = find.byWidgetPredicate((widget) =>
        widget is RewardedAdButton && widget.placement == placement);
    expect(button, findsOneWidget, reason: placement);
    expect(
        find.descendant(
            of: button, matching: find.byIcon(Icons.play_circle_filled_rounded)),
        ad ? findsOneWidget : findsNothing,
        reason: '$placement $language');
    final label = find.descendant(
        of: button,
        matching: find.byWidgetPredicate((widget) =>
            widget is Text && (widget.data ?? '').characters.length > 3));
    final text = tester.widget<Text>(label).data!;
    expect(text.toLowerCase().contains(words[language]!.toLowerCase()), ad,
        reason: '$placement $language: $text');
    final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: label, matching: find.byType(RichText)));
    expect(paragraph.didExceedMaxLines, isFalse,
        reason: '$placement $language: $text');
  }

  for (final language in words.keys) {
    for (final ad in [true, false]) {
      testWidgets('$language, ${ad ? 'with ads' : 'without ads'}',
          (tester) async {
        for (final width in [320.0, 411.0]) {
          // High enough for the longest answers: only the width counts here.
          final quiz = await QuizHarness.pump(tester,
              language: language, size: Size(width, 1500), adsRemoved: !ad);
          look(tester, language, 'quiz_hint', ad: ad);
          await quiz.answer(right: false);
          await tester.pump(AfterRest.rest);
          look(tester, language, 'quiz_extra_life', ad: ad);
          await tester.pump(const Duration(seconds: 4));
          await tester.pump(const Duration(seconds: 1));
          for (var i = 0; i < 4; i++) {
            await quiz.answer(right: true);
            await tester.pump(const Duration(seconds: 2));
            await tester.pump(const Duration(milliseconds: 400));
          }
          await tester.pump(const Duration(seconds: 1));
          expect(find.byType(BottomSheet), findsOneWidget);
          look(tester, language, 'quiz_double_score', ad: ad);
          await quiz.close();

          FakeAds.install();
          await pumpPage(tester, const AchievementsPage(),
              language: language, width: width, height: 850, adsRemoved: !ad);
          await tester.pump(AfterRest.rest);
          look(tester, language, 'achievement_hint', ad: ad);
          await quiz.close();
          AdService().resetEntitlementForTesting();
        }
      });
    }
  }
}
