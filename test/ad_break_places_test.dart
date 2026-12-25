import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/stage/stage_parts.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'audio_fakes.dart';
import 'fakes/fake_ad_breaks.dart';
import 'layout_harness.dart';
import 'quiz_harness.dart' show QuizHarness;

/// What counts towards the next full-screen ad, and where one may come.
void main() {
  late FakeAdBreaks breaks;
  late FakeAudio audio;

  setUpAll(loadAppFonts);
  setUp(() {
    audio = FakeAudio.install();
    breaks = FakeAdBreaks(hold: true);
  });
  tearDown(() => AdService().resetEntitlementForTesting());

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  testWidgets('the stage counts every animal once and never offers a break',
      (tester) async {
    final Animal lion = AnimalRepository.animals.first;
    await pumpPage(tester, StagePage(animal: lion),
        language: 'en-US', width: 360, breaks: breaks);
    expect(breaks.animals, 1);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byType(CallPaw));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(breaks.animals, 1);
    await tester.tap(find.byType(NeighbourBoard).last);
    await tester.pump();
    expect(breaks.animals, 2);
    await close(tester);
    expect(breaks.offered, 0);
  });

  group('the quiz', () {
    Future<QuizHarness> open(WidgetTester tester) =>
        QuizHarness.pump(tester, breaks: breaks);

    testWidgets('offers one break on the way home, not before', (tester) async {
      final quiz = await open(tester);
      await quiz.finishQuiz(right: 3);
      expect(breaks.offered, 0);
      await tester.tap(find.text('finish'.tr()));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(breaks.offered, 1);
      expect(find.byType(QuizPage), findsNothing);
      await quiz.close();
    });

    testWidgets('begins again only after the break', (tester) async {
      final quiz = await open(tester);
      await quiz.finishQuiz(right: 3);
      await quiz.tapText('play_again'.tr());
      await tester.pump(const Duration(seconds: 1));
      expect(breaks.offered, 1);
      final last = quiz.questions;
      breaks.close();
      await tester.pump();
      expect(quiz.questions, isNot(same(last)));
      expect(quiz.index, 0);
      await quiz.close();
    });

    testWidgets('left in the middle offers none', (tester) async {
      final quiz = await open(tester);
      await quiz.answer(right: true);
      Navigator.pop(tester.element(find.byType(QuizPage)));
      await tester.pumpAndSettle();
      expect(breaks.offered, 0);
      await quiz.close();
    });
  });

  group('the game of sounds', () {
    late GameProvider game;

    Future<void> open(WidgetTester tester) async {
      await pumpPage(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => const SoundGuessGamePage())),
            child: const Text('open'),
          ),
        ),
        language: 'en-US',
        width: 360,
        breaks: breaks,
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      game = tester.element(find.byType(SoundGuessGamePage)).read();
    }

    Future<void> lose(WidgetTester tester) async {
      final wrong = game.currentOptions
          .firstWhere((animal) => animal != game.correctAnimal);
      await tester.tap(find.text(wrong.name.tr()));
      // The answer is shown for a moment, then the end screen slides in.
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(game.isGameOver, isTrue);
    }

    testWidgets('offers one break on the way home, not before', (tester) async {
      await open(tester);
      await lose(tester);
      expect(breaks.offered, 0);
      await tester.tap(find.text('sound_guess_go_home'.tr()));
      await tester.pump(const Duration(seconds: 1));
      expect(breaks.offered, 1);
      await close(tester);
    });

    testWidgets('offers it to the back button of the system, too',
        (tester) async {
      await open(tester);
      await lose(tester);
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));
      expect(breaks.offered, 1);
      await close(tester);
    });

    testWidgets('begins again only after the break', (tester) async {
      await open(tester);
      await lose(tester);
      final played = audio.started.length;
      await tester.tap(find.text('play_again'.tr()));
      await tester.pump(const Duration(seconds: 2));
      expect(breaks.offered, 1);
      expect(audio.started, hasLength(played), reason: 'silent under the ad');
      breaks.close();
      await tester.pump(const Duration(seconds: 1));
      expect(game.isGameOver, isFalse);
      expect(audio.started.length, greaterThan(played));
      await close(tester);
    });

    testWidgets('left in the middle offers none', (tester) async {
      await open(tester);
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));
      expect(breaks.offered, 0);
      await close(tester);
    });
  });
}
