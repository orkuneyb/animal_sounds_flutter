import 'dart:io';

import 'package:animal_sounds_flutter/games/quiz_parts.dart';
import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';
import 'quiz_harness.dart';

/// What every ad with a gift promises a child: it comes only after a tap on
/// its button, and who leaves it early or gets none keeps all there was.
///
/// That the button says an ad comes is held by ad_label_test.dart; the badges
/// by badge_hint_test.dart; leaving early at "another chance" by
/// quiz_page_test.dart.
void main() {
  setUpAll(loadAppFonts);
  tearDown(() => AdService().resetEntitlementForTesting());

  const hint = 'Watch ad for a hint';
  const chance = 'Watch ad for another chance';
  const doubling = 'Watch ad to double score';

  List<AnswerMark> marks(WidgetTester tester) => [
        for (final tile in tester.widgetList<AnswerTile>(find.byType(AnswerTile)))
          tile.mark,
      ];

  /// How an offer can end without its gift. The first three open an ad.
  final ends = <String, Future<void> Function(FakeAds ads)?>{
    'left early': (ads) => ads.close(),
    'left after a long while': (ads) => ads.close(),
    'could not be shown': (ads) => ads.failToShow(),
    'did not load': null,
  };

  for (final MapEntry(key: name, value: end) in ends.entries) {
    Future<QuizHarness> open(WidgetTester tester) =>
        QuizHarness.pump(tester, adCanLoad: end != null);

    Future<void> tryOffer(
        WidgetTester tester, QuizHarness h, String offer) async {
      final before = h.ads.shown.length;
      await h.tapText(offer);
      expect(h.ads.shown, hasLength(before + (end == null ? 0 : 1)));
      if (name == 'left after a long while') {
        await tester.pump(const Duration(seconds: 29));
      }
      await end?.call(h.ads);
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('hint, the ad $name: the question is as it was',
        (tester) async {
      final h = await open(tester);
      final question = h.question;
      await tryOffer(tester, h, hint);
      expect(h.index, 0);
      expect(h.question, same(question));
      expect(marks(tester), everyElement(AnswerMark.none));
      expect(find.text(hint).hitTestable(), findsOneWidget,
          reason: 'it can be tried again');

      // Every right answer still counts, this one too.
      await h.finishQuiz(right: 5);
      expect(find.text('5/5'), findsOneWidget);
      await h.close();
    });

    testWidgets('another chance, the ad $name: the points stay',
        (tester) async {
      final h = await open(tester);
      await h.answer(right: true);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 400));
      expect(h.index, 1);
      await h.answer(right: false);
      await tryOffer(tester, h, chance);
      expect(h.index, 1);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 400));
      expect(h.index, 2, reason: 'the quiz goes on');

      for (var i = 0; i < 3; i++) {
        await h.answer(right: true);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(milliseconds: 400));
      }
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('4/5'), findsOneWidget);
      await h.close();
    });

    testWidgets('double score, the ad $name: the result stays and is saved',
        (tester) async {
      final h = await open(tester);
      await h.finishQuiz(right: 4);
      await tryOffer(tester, h, doubling);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('4/5'), findsOneWidget);
      expect(find.text('80%'), findsOneWidget);
      expect(find.text('score_doubled'.tr()), findsNothing);
      // A note at the lower edge of the page would lie behind the results.
      final noAd = name == 'did not load' || name == 'could not be shown';
      expect(find.text('ad_not_ready'.tr()).hitTestable(),
          noAd ? findsOneWidget : findsNothing);

      await h.tapText('Play Again');
      await tester.pump(const Duration(seconds: 1));
      expect(h.quiz.scores.single.correctAnswers, 4);
      expect(h.quiz.highestScore, 80);
      await h.close();
    });
  }

  testWidgets('no ad with a gift starts by itself in the quiz', (tester) async {
    final h = await QuizHarness.pump(tester);
    expect(AdService().isRewardedAdReady, isTrue, reason: 'one is waiting');
    // A child who only looks, then answers wrong each time, then waits.
    await tester.pump(const Duration(minutes: 1));
    expect(h.index, 0);
    await h.finishQuiz(right: 0);
    expect(find.text(doubling), findsOneWidget);
    await tester.pump(const Duration(minutes: 1));
    expect(h.ads.shown, isEmpty);
    await h.close();
  });

  testWidgets('nor on the page of the badges', (tester) async {
    final ads = FakeAds.install();
    await pumpPage(tester, const AchievementsPage(),
        language: 'en-US', width: 411, height: 850, adsRemoved: false);
    await tester.pump(const Duration(minutes: 1));
    expect(AdService().isRewardedAdReady, isTrue, reason: 'one is waiting');
    expect(ads.shown, isEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  test('only the button that says so opens an ad with a gift', () {
    final callers = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            file.readAsStringSync().contains('showRewardedAd('))
          file.uri.pathSegments.last,
    ];
    expect(callers,
        unorderedEquals(['ad_service.dart', 'rewarded_ad_button.dart']));
  });
}
