import 'package:animal_sounds_flutter/games/quiz_parts.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/widgets/after_rest.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'quiz_harness.dart';

/// A new question comes up where a finger has just tapped something else. The
/// second tap of a child who taps twice must not count as an answer.
void main() {
  setUpAll(loadAppFonts);
  tearDown(() => AdService().resetEntitlementForTesting());

  const between = Duration(milliseconds: 250);

  bool answered(QuizHarness quiz) => quiz.question.userAnswer != null;

  group('the quiz', () {
    testWidgets('a double tap on "Play again" answers nothing',
        (tester) async {
      final quiz = await QuizHarness.pump(tester);
      await quiz.finishQuiz(right: 3);
      final button = tester.getCenter(find.text('play_again'.tr()));
      await quiz.tapText('play_again'.tr());
      await tester.pump(const Duration(milliseconds: 400));
      // It lies on an answer of the new question.
      for (var i = 0; i < 6; i++) {
        await tester.tapAt(button);
        await tester.tapAt(tester.getCenter(find.byType(AnswerTile).last));
        await tester.pump(between);
      }
      expect(answered(quiz), isFalse);

      // Rested, the finger answers at once.
      await tester.pump(AfterRest.rest);
      await tester.pump();
      await tester.tap(find.text(quiz.question.options.first));
      await tester.pump();
      expect(answered(quiz), isTrue);
      await quiz.close();
    });

    testWidgets('a finger that drums on one answer gives only that one',
        (tester) async {
      final quiz = await QuizHarness.pump(tester);
      await quiz.answer(right: true);
      final place = tester.getCenter(find.byType(AnswerTile).at(1));
      for (var i = 0; i < 20; i++) {
        await tester.tapAt(place);
        await tester.pump(between);
      }
      expect(quiz.index, 1);
      expect(answered(quiz), isFalse);
      await quiz.close();
    });

    testWidgets('its speakers wait with the answers, the question does not',
        (tester) async {
      final quiz = await QuizHarness.pump(tester);
      await quiz.answer(right: true);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 100));
      expect(quiz.index, 1);
      final spoken = quiz.audio.spoken.length;
      await tester.tap(find.byIcon(Icons.volume_up_rounded).first);
      await tester.pump(const Duration(milliseconds: 100));
      expect(quiz.audio.spoken, hasLength(spoken + 1));
      await quiz.close();
    });
  });

  group('the game of sounds', () {
    late GameProvider game;

    Future<void> open(WidgetTester tester) async {
      FakeAudio.install();
      await pumpPage(tester, const SoundGuessGamePage(),
          language: 'en-US', width: 411, height: 915);
      await tester.pump(const Duration(seconds: 1));
      game = tester.element(find.byType(SoundGuessGamePage)).read();
    }

    Finder option({required bool right}) => find.text(game.currentOptions
        .firstWhere((animal) =>
            (animal.index == game.correctAnimal!.index) == right)
        .name
        .tr());

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    }

    testWidgets('a double tap on "Play again" does not end the new game',
        (tester) async {
      await open(tester);
      await tester.tap(option(right: false));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(game.isGameOver, isTrue);
      await tester.tap(find.text('play_again'.tr()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(game.isGameOver, isFalse);
      for (var i = 0; i < 6; i++) {
        await tester.tap(option(right: false), warnIfMissed: false);
        await tester.pump(between);
      }
      await tester.pump(const Duration(seconds: 3));
      expect(game.isGameOver, isFalse);

      await tester.tap(option(right: true));
      await tester.pump(const Duration(milliseconds: 100));
      expect(game.currentScore, 1);
      await close(tester);
    });

    testWidgets('nor does a finger that drums on the right answer',
        (tester) async {
      await open(tester);
      final place = tester.getCenter(option(right: true));
      for (var i = 0; i < 24; i++) {
        await tester.tapAt(place);
        await tester.pump(between);
      }
      expect(game.isGameOver, isFalse);
      expect(game.currentScore, 1);
      await close(tester);
    });
  });
}
