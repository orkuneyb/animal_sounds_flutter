import 'package:animal_sounds_flutter/games/quiz_parts.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/widgets/after_rest.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'quiz_harness.dart';

const extraLife = 'Watch ad for another chance';
const doubleScore = 'Watch ad to double score';

void main() {
  group('the answers stay where they are', () {
    for (final (name, size) in const [
      ('on a small phone', Size(360, 592)),
      ('on a phone', Size(411, 850)),
      ('lying down', Size(740, 360)),
      ('on a tablet', Size(800, 1232)),
    ]) {
      testWidgets(name, (tester) async {
        final h = await QuizHarness.pump(tester, size: size);
        List<Rect> tiles() => [
              for (final tile in find.byType(AnswerTile).evaluate())
                tester.getRect(find.byWidget(tile.widget)),
            ];
        final before = tiles();
        expect(before, hasLength(4));
        final hint = tester.getRect(find.text('Watch ad for a hint'));
        await h.tapText('Watch ad for a hint');
        await h.ads.earnReward();
        await h.ads.close();
        await tester.pump(const Duration(milliseconds: 100));
        expect(tiles(), before, reason: 'after the hint');
        expect(find.text('Watch ad for a hint').hitTestable(), findsNothing);

        // Whatever is offered now comes where the hint was, not at an answer.
        final wrong = h.question.options.indexed
            .where((option) => option.$2 != h.question.correctAnswer)
            .map((option) => option.$1)
            .firstWhere((i) =>
                tester.widgetList<AnswerTile>(find.byType(AnswerTile))
                    .elementAt(i).mark !=
                AnswerMark.gone);
        await tester.ensureVisible(find.byType(AnswerTile).at(wrong));
        await tester.pump();
        await tester.tapAt(tester.getTopLeft(find.byType(AnswerTile).at(wrong)) +
            const Offset(40, 30));
        await tester.pump();
        final chance = tester.getRect(find.text(extraLife));
        for (final tile in tiles()) {
          expect(chance.overlaps(tile), isFalse, reason: 'another chance');
        }
        expect(hint.isEmpty, isFalse);
        await h.close();
      });
    }

    testWidgets('and the hint of the next question takes no touch at first',
        (tester) async {
      final h = await QuizHarness.pump(tester);
      final hint = find.text('Watch ad for a hint');
      for (var question = 0; question < 4; question++) {
        await tester.pump(AfterRest.rest);
        await h.answer(right: true);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(h.index, question + 1);
        for (var i = 0; i < 3; i++) {
          await tester.tap(hint, warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(h.ads.shown, isEmpty, reason: 'question ${question + 2}');
      }
      await tester.pump(AfterRest.rest);
      await tester.tap(hint);
      await tester.pump();
      expect(h.ads.shown, hasLength(1));
      await h.close();
    });

    testWidgets('and another chance takes no touch at first', (tester) async {
      final h = await QuizHarness.pump(tester);
      await h.answer(right: false);
      final chance = find.text(extraLife);
      for (var i = 0; i < 4; i++) {
        await tester.tap(chance, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(h.ads.shown, isEmpty);
      await tester.pump(AfterRest.rest);
      await tester.tap(chance);
      await tester.pump();
      expect(h.ads.shown, hasLength(1));
      await h.close();
    });
  });

  group('extra life', () {
    testWidgets('watching the ad gives the question back', (tester) async {
      final h = await QuizHarness.pump(tester);
      await h.answer(right: false);
      await h.tapText(extraLife);
      expect(h.ads.shown, hasLength(1));

      // The quiz waits for as long as the ad runs.
      await tester.pump(const Duration(seconds: 30));
      expect(h.index, 0);

      await h.ads.earnReward();
      await tester.pump();
      await h.ads.close();
      await tester.pump(const Duration(seconds: 10));
      expect(h.index, 0);
      expect(find.text(extraLife), findsNothing);

      await h.answer(right: true);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(h.index, 1);
      expect(find.text('1'), findsOneWidget, reason: 'the score badge');
      await h.close();
    });

    testWidgets('closing the ad early goes on with the quiz', (tester) async {
      final h = await QuizHarness.pump(tester);
      await h.answer(right: false);
      await h.tapText(extraLife);
      await tester.pump(const Duration(seconds: 30));
      await h.ads.close();
      await tester.pump();
      expect(h.index, 0);

      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(h.index, 1);
      await h.close();
    });

    testWidgets('an ad that cannot be shown goes on with the quiz',
        (tester) async {
      final h = await QuizHarness.pump(tester);
      await h.answer(right: false);
      await h.tapText(extraLife);
      await h.ads.failToShow();
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(h.index, 1);
      await h.close();
    });

    testWidgets('leaving it alone goes on with the quiz', (tester) async {
      final h = await QuizHarness.pump(tester);
      await h.answer(right: false);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(h.index, 1);
      await h.close();
    });

    testWidgets('is a gift without an ad once ads are removed', (tester) async {
      final h = await QuizHarness.pump(tester, adsRemoved: true);
      await h.answer(right: false);
      await h.tapText('Get another chance');
      await tester.pump(const Duration(seconds: 10));
      expect(h.ads.shown, isEmpty);
      expect(h.index, 0);
      await h.answer(right: true);
      await h.close();
    });
  });

  group('double score', () {
    testWidgets('doubles what is shown, saves what was earned', (tester) async {
      final h = await QuizHarness.pump(tester);
      await h.finishQuiz(right: 4);
      expect(find.text('4/5'), findsOneWidget);
      expect(find.text('80%'), findsOneWidget);

      await h.tapText(doubleScore);
      await h.ads.earnReward();
      await tester.pump();
      await h.ads.close();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('8'), findsOneWidget);
      expect(find.text('16'), findsNothing);
      expect(find.text('80%'), findsOneWidget, reason: 'never above 100%');

      await h.tapText('Play Again');
      await tester.pump(const Duration(seconds: 1));
      expect(h.quiz.scores.single.correctAnswers, 4);
      expect(h.quiz.scores.single.totalQuestions, 5);
      expect(h.quiz.highestScore, 80);
      await h.close();
    });
  });

  group('speech and sounds', () {
    testWidgets('the end of the quiz is read out once, with praise if earned',
        (tester) async {
      for (final (right, said) in [
        for (final n in [5, 4, 3, 0])
          (
            n,
            [
              'Quiz completed!',
              'You got $n correct answers out of 5 questions',
              'Your success rate is ${n * 20} percent',
              if (n > 3) 'Great Job!',
            ]
          ),
      ]) {
        final h = await QuizHarness.pump(tester);
        await h.finishQuiz(right: right);
        expect(h.said, said.take(1));
        for (var i = 0; i < 5; i++) {
          await finishSpeech();
          await tester.pump(const Duration(seconds: 1));
        }
        expect(h.said, said, reason: '$right right');
        await h.close();
      }
    });

    testWidgets('Play again ends the results of the old quiz', (tester) async {
      final h = await QuizHarness.pump(tester);
      await h.finishQuiz(right: 5);
      expect(h.said, hasLength(1));

      final stops = h.audio.speechStops;
      await h.tapText('Play Again');
      expect(h.audio.speechStops, greaterThan(stops));
      // Some engines also report the end of a text that was stopped.
      await finishSpeech();
      await tester.pump(const Duration(seconds: 5));
      expect(h.said, hasLength(1));

      // Speech in the new quiz must not wake the old results either.
      await tester.tap(find.byIcon(Icons.volume_up_rounded).last);
      await tester.pump(const Duration(milliseconds: 100));
      expect(h.said, hasLength(2));
      await finishSpeech();
      await finishSpeech();
      await tester.pump(const Duration(seconds: 5));
      expect(h.said, hasLength(2));
      await h.close();
    });

    testWidgets('results that were about to be read stay silent after leaving',
        (tester) async {
      final h = await QuizHarness.pump(tester);
      for (var i = 0; i < 5; i++) {
        await h.answer(right: true);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 200));
      expect(h.said, isEmpty);
      // Sooner than the buttons there take a touch.
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 5));
      expect(h.said, isEmpty);
      await h.close();
    });

    testWidgets('the next question silences speech and sound', (tester) async {
      final h = await QuizHarness.pump(tester);
      await tester.tap(find.byIcon(Icons.volume_up_rounded).first);
      await tester.pump(const Duration(milliseconds: 100));
      final stops = h.audio.speechStops;
      await h.answer(right: true);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(h.index, 1);
      expect(h.audio.speechStops, greaterThan(stops));
      expect(h.audio.playing, isEmpty);
      await h.close();
    });

    testWidgets('every question is read by itself, once', (tester) async {
      final h = await QuizHarness.pump(tester);
      await tester.pump(const Duration(seconds: 20));
      expect(h.audio.spoken, [h.question.question]);
      await h.answer(right: true);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));
      expect(h.index, 1);
      expect(h.audio.spoken, hasLength(2));
      expect(h.audio.spoken.last, h.question.question);
      await h.close();
    });

    testWidgets('after the question about a sound the animal calls',
        (tester) async {
      final h = await QuizHarness.pump(tester);
      await h.showSoundQuestion();
      await h.answer(right: true);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));
      expect(h.audio.spoken.last, h.question.question);
      expect(h.audio.started, isEmpty, reason: 'not while it is read');
      await finishSpeech();
      await tester.pump(const Duration(milliseconds: 100));
      expect(h.audio.playing, [h.question.soundPath!.split('/').last]);
      await h.close();
    });

    testWidgets('who answers during the question hears no more of it',
        (tester) async {
      final h = await QuizHarness.pump(tester);
      await h.showSoundQuestion();
      await h.answer(right: true);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));
      final stops = h.audio.speechStops;
      await h.answer(right: true);
      expect(h.audio.speechStops, greaterThan(stops));
      await tester.pump(const Duration(milliseconds: 500));
      expect(h.audio.started, isEmpty);
      await h.close();
    });

    testWidgets('speech and an animal sound never overlap', (tester) async {
      final h = await QuizHarness.pump(tester);
      await h.showSoundQuestion();
      final sound = find.byIcon(Icons.graphic_eq_rounded);
      final speech = find.byIcon(Icons.volume_up_rounded).first;

      await tester.tap(sound);
      await tester.pump(const Duration(milliseconds: 100));
      expect(h.audio.playing, hasLength(1));

      final spoken = h.audio.spoken.length;
      await tester.tap(speech);
      await tester.pump(const Duration(milliseconds: 100));
      expect(h.audio.spoken, hasLength(spoken + 1));
      expect(h.audio.playing, isEmpty);

      final stops = h.audio.speechStops;
      await tester.tap(sound);
      await tester.pump(const Duration(milliseconds: 100));
      expect(h.audio.playing, hasLength(1));
      expect(h.audio.speechStops, greaterThan(stops));

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(h.audio.playing, isEmpty);
      await h.close();
    });
  });

  testWidgets('system back on the results saves the score and goes home',
      (tester) async {
    final h = await QuizHarness.pump(tester);
    await h.finishQuiz(right: 3);
    expect(h.said, hasLength(1));

    await tester.binding.handlePopRoute();
    await tester.pump();
    await finishSpeech();
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('home'), findsOneWidget);
    expect(h.quiz.scores.single.correctAnswers, 3);
    expect(h.said, hasLength(1));
    await h.close();
  });

  testWidgets('leaving after an answer does not start the next question',
      (tester) async {
    final h = await QuizHarness.pump(tester);
    await h.answer(right: false);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('home'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await h.close();
  });

  testWidgets('a quiz can be played to the end in landscape', (tester) async {
    final h = await QuizHarness.pump(tester, size: const Size(740, 360));
    for (var i = 0; i < 5; i++) {
      final wrong = h.question.options
          .firstWhere((option) => option != h.question.correctAnswer);
      await tester.ensureVisible(find.text(wrong));
      await tester.pump(const Duration(milliseconds: 400));
      await h.answer(right: false);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(AfterRest.rest);
      expect(find.text(extraLife).hitTestable(), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pump(const Duration(seconds: 1));
    await tester.ensureVisible(find.text('Finish'));
    await tester.pump(const Duration(milliseconds: 400));
    await h.tapText('Finish');
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('home'), findsOneWidget);
    await h.close();
  });

  group('start page', () {
    for (final (name, size) in const [
      ('landscape', Size(740, 360)),
      ('portrait', Size(360, 740)),
      ('small portrait', Size(320, 480)),
    ]) {
      testWidgets('the Start button can be reached in $name', (tester) async {
        final h = await QuizHarness.pump(tester,
            page: const QuizStartPage(), size: size, adsRemoved: true);
        final start = find.text('Start Quiz');
        await tester.ensureVisible(start);
        await tester.pump(const Duration(milliseconds: 500));
        expect(start.hitTestable(), findsOneWidget);
        await h.close();
      });
    }
  });
}
