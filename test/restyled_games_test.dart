import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/widgets/after_rest.dart';
import 'package:animal_sounds_flutter/widgets/comparison_bar_widget.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'quiz_harness.dart' show QuizHarness, finishSpeech;

/// What can be done in the games that got the look of 2.0 in phase 6. All of
/// it was written, and passed, before their look changed.
void main() {
  setUpAll(loadAppFonts);

  final right = find.byIcon(Icons.check_circle_rounded);
  final wrong = find.byIcon(Icons.cancel_rounded);

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  group('the quiz', () {
    // A phone that is turned, a foldable that is opened, half a screen.
    for (final (before, after) in const [
      (Size(800, 1280), Size(1280, 800)),
      (Size(411, 850), Size(411, 420)),
    ]) {
      testWidgets('goes on with its questions when $before becomes $after',
          (tester) async {
        final h = await QuizHarness.pump(tester, size: before);
        final asked = [...h.questions];
        await h.tapText('watch_ad_hint'.tr());
        await h.ads.earnReward();
        await h.ads.close();
        await wait(tester);
        tester.view.physicalSize = after;
        await wait(tester);
        expect(h.questions, asked);
        // On the low screen the answers have to be pulled up first.
        await tester.ensureVisible(find.text(h.question.correctAnswer));
        await wait(tester);
        await h.answer(right: true);
        expect(right, findsOneWidget);
        await h.close();
      });
    }

    testWidgets('takes two wrong answers away for an ad', (tester) async {
      final h = await QuizHarness.pump(tester);
      await h.tapText('watch_ad_hint'.tr());
      await h.ads.earnReward();
      await h.ads.close();
      await wait(tester);

      final gone = [
        for (final option in h.question.options)
          if (tester.widget<Text>(find.text(option)).style!.decoration ==
              TextDecoration.lineThrough)
            option,
      ];
      expect(gone, hasLength(2));
      expect(gone, isNot(contains(h.question.correctAnswer)));
      expect(find.text('hint_used'.tr()), findsOneWidget);
      expect(find.text('watch_ad_hint'.tr()).hitTestable(), findsNothing);

      await tester.tap(find.text(gone.first), warnIfMissed: false);
      await tester.pump();
      expect(wrong, findsNothing, reason: 'it is no answer any more');
      expect(right, findsNothing);
      await h.answer(right: true);
      expect(right, findsOneWidget);
      await h.close();
    });

    for (final (adsRemoved, event) in [
      (false, 'rewarded_ad_watched'),
      (true, 'reward_granted_premium'),
    ]) {
      testWidgets('counts a hint as $event', (tester) async {
        final events = <String>[];
        AnalyticsService().setBackend(
            (name, parameters) async => events.add('$name $parameters'));
        addTearDown(() => AnalyticsService().setBackend(null));
        final h = await QuizHarness.pump(tester, adsRemoved: adsRemoved);
        await h.tapText((adsRemoved ? 'premium_hint' : 'watch_ad_hint').tr());
        if (!adsRemoved) {
          expect(events.where((e) => e.startsWith('reward')), isEmpty);
          await h.ads.earnReward();
          await h.ads.close();
        }
        await wait(tester);
        expect(events.where((e) => e.startsWith('reward')),
            [allOf(startsWith(event), contains('quiz_hint'))]);
        await h.close();
      });
    }

    testWidgets('marks the right answer and the wrong one', (tester) async {
      final h = await QuizHarness.pump(tester);
      final question = h.question;
      final chosen = question.options
          .firstWhere((option) => option != question.correctAnswer);
      expect(right, findsNothing);
      await h.answer(right: false);
      await tester.pump(const Duration(milliseconds: 400));
      double row(Finder what) => tester.getCenter(what).dy;
      expect(row(right),
          moreOrLessEquals(row(find.text(question.correctAnswer)), epsilon: 2));
      expect(row(wrong), moreOrLessEquals(row(find.text(chosen)), epsilon: 2));
      await h.close();
    });

    testWidgets('reads the question and every answer aloud', (tester) async {
      final h = await QuizHarness.pump(tester);
      final speakers = find.byIcon(Icons.volume_up_rounded);
      expect(speakers, findsNWidgets(5));
      // The question was read by itself.
      expect(h.audio.spoken, [h.question.question]);
      h.audio.spoken.clear();
      for (var i = 0; i < 5; i++) {
        await tester.tap(speakers.at(i));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(h.audio.spoken, [h.question.question, ...h.question.options]);
      expect(right, findsNothing, reason: 'listening is not answering');
      await h.close();
    });

    for (final (score, stars) in const [(5, 3), (4, 3), (3, 0), (0, 0)]) {
      testWidgets('gives $stars stars for $score right answers',
          (tester) async {
        final h = await QuizHarness.pump(tester);
        await h.finishQuiz(right: score);
        Finder shown(IconData icon) => find.descendant(
            of: find.byType(BottomSheet), matching: find.byIcon(icon));
        expect(find.text('$score/5'), findsOneWidget);
        expect(shown(Icons.star_rounded), findsNWidgets(stars));
        expect(shown(Icons.star_outline_rounded), findsNothing);
        await h.close();
      });
    }
  });

  group('guessing the sound', () {
    late FakeAudio audio;
    setUp(() => audio = FakeAudio.install());

    Future<GameProvider> open(WidgetTester tester) async {
      await pumpPage(tester, const SoundGuessGamePage(),
          language: 'en-US', width: 411, height: 915, devicePixelRatio: 1);
      await wait(tester);
      // First it says what is asked here, then the animal calls.
      expect(audio.spoken, ['quiz_questions.which_animal_sound'.tr()]);
      expect(audio.started, isEmpty);
      await finishSpeech();
      await wait(tester);
      return tester.element(find.byType(SoundGuessGamePage)).read<GameProvider>();
    }

    Future<void> answer(WidgetTester tester, GameProvider game,
        {required bool well}) async {
      final animal = game.currentOptions.firstWhere(
          (animal) => (animal.index == game.correctAnimal!.index) == well);
      await tester.pump(AfterRest.rest);
      await tester.pump();
      await tester.tap(find.text(animal.name.tr()));
      await tester.pump(const Duration(milliseconds: 300));
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    }

    testWidgets('a right answer counts and the next sound comes',
        (tester) async {
      final game = await open(tester);
      expect(audio.started, hasLength(1));
      for (var score = 1; score <= 2; score++) {
        await answer(tester, game, well: true);
        expect(right, findsOneWidget);
        expect(wrong, findsNothing);
        await wait(tester);
        expect(game.currentScore, score);
        expect(right, findsNothing);
        expect(audio.started, hasLength(score + 1));
      }
      expect(find.text('2'), findsWidgets);
      await close(tester);
    });

    testWidgets('a wrong answer shows the right one and ends the game',
        (tester) async {
      final game = await open(tester);
      await answer(tester, game, well: true);
      await wait(tester);
      await answer(tester, game, well: false);
      expect(right, findsOneWidget);
      expect(wrong, findsOneWidget);
      await wait(tester);
      expect(find.text('sound_guess_game_over'.tr()), findsOneWidget);
      expect(find.text('sound_guess_new_high_score'.tr()), findsOneWidget);

      await tester.tap(find.text('play_again'.tr()));
      await wait(tester);
      expect(find.text('sound_guess_game_over'.tr()), findsNothing);
      expect(game.currentScore, 0);
      expect(game.highScore, 1);
      expect(find.text('0'), findsOneWidget, reason: 'the score');
      expect(find.text('1'), findsOneWidget, reason: 'the record');
      await close(tester);
    });

    testWidgets('a tap during the question starts the sound once',
        (tester) async {
      await pumpPage(tester, const SoundGuessGamePage(),
          language: 'en-US', width: 411, height: 915, devicePixelRatio: 1);
      await wait(tester);
      final stops = audio.speechStops;
      await tester.tap(find.byIcon(Icons.volume_up_rounded));
      await wait(tester);
      expect(audio.speechStops, greaterThan(stops));
      expect(audio.started, hasLength(1));
      await tester.pump(const Duration(seconds: 8));
      expect(audio.started, hasLength(1));
      await close(tester);
    });

    testWidgets('a tap plays the sound again', (tester) async {
      await open(tester);
      audio.finish();
      await wait(tester);
      await tester.tap(find.byIcon(Icons.volume_up_rounded));
      await wait(tester);
      expect(audio.started, hasLength(2));
      expect(audio.started.toSet(), hasLength(1));
      await close(tester);
    });
  });

  group('the comparison', () {
    Animal named(String name) =>
        AnimalRepository.animals.firstWhere((animal) => animal.name == name);
    final lion = named('lion'), elephant = named('elephant');
    final cow = named('cow');

    Future<void> choose(WidgetTester tester, Finder place, Animal animal) async {
      await tester.tap(place);
      await tester.pumpAndSettle();
      final name = find.descendant(
          of: find.byType(GridView), matching: find.text(animal.name.tr()));
      await tester.scrollUntilVisible(name, 200,
          scrollable: find.descendant(
              of: find.byType(GridView), matching: find.byType(Scrollable)));
      await tester.pumpAndSettle();
      await tester.tap(name);
      await tester.pumpAndSettle();
    }

    double x(WidgetTester tester, Animal animal) =>
        tester.getCenter(find.text(animal.name.tr())).dx;

    testWidgets('starts once two animals are chosen', (tester) async {
      FakeAudio.install();
      await pumpPage(tester, const ComparePage(),
          language: 'en-US', width: 411, height: 2600, devicePixelRatio: 1);
      final select = find.text('compare_select'.tr());
      final both = find.text('compare_play_both'.tr());
      final swap = find.byIcon(Icons.swap_horiz_rounded);
      expect(select, findsNWidgets(2));
      await choose(tester, select.first, lion);
      expect(find.byType(ComparisonBarWidget), findsNothing);
      expect(both, findsNothing);
      expect(swap, findsNothing);
      await choose(tester, select, elephant);
      expect(find.byType(ComparisonBarWidget), findsNWidgets(3));
      expect(both, findsOneWidget);
      for (final animal in [lion, elephant]) {
        expect(find.text(animal.habitat.tr()), findsOneWidget);
        expect(find.text(animal.diet.tr()), findsOneWidget);
      }

      expect(x(tester, lion), lessThan(x(tester, elephant)));
      await tester.tap(swap);
      await tester.pumpAndSettle();
      expect(x(tester, lion), greaterThan(x(tester, elephant)));

      // Another animal takes the place of the one that is tapped.
      await choose(tester, find.text(elephant.name.tr()), cow);
      expect(find.text(elephant.name.tr()), findsNothing);
      expect(x(tester, cow), lessThan(x(tester, lion)));
      expect(find.text(cow.habitat.tr()), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
  });
}
