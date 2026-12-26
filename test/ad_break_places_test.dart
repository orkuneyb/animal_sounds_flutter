import 'dart:convert';

import 'package:animal_sounds_flutter/album/sticker.dart';
import 'package:animal_sounds_flutter/front/round_card.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/stage/stage_parts.dart';
import 'package:animal_sounds_flutter/widgets/after_rest.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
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

  /// Lets a page slide in or out; the animals on it never stand still.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder there) async {
    await tester.tap(there);
    await settle(tester);
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settle(tester);
  }

  group('the album', () {
    Finder place(String name) => find.byWidgetPredicate(
        (widget) => widget is Sticker && widget.animal.name == name);

    /// The page of the house; only the dog was found so far.
    Future<void> open(WidgetTester tester) {
      final dog = AnimalRepository.animals
          .firstWhere((animal) => animal.name == 'dog');
      return pumpPage(
        tester,
        AlbumPage(start: walk.indexOf(AnimalHome.house)),
        language: 'en-US',
        width: 360,
        breaks: breaks,
        saved: {
          'animal_discoveries': jsonEncode({
            '${dog.index}': {'animalId': dog.index, 'soundListened': true},
          }),
        },
      );
    }

    testWidgets('offers one break on the way back from the stage',
        (tester) async {
      await open(tester);
      await tapAndSettle(tester, place('dog'));
      expect(find.byType(StagePage), findsOneWidget);
      expect(breaks.animals, 1);
      expect(breaks.offered, 0);
      await back(tester);
      expect(find.byType(StagePage), findsNothing);
      expect(breaks.offered, 1);
      await close(tester);
    });

    testWidgets('offers one break on the way back from a home', (tester) async {
      await open(tester);
      await tapAndSettle(tester, place('cat'));
      expect(find.byType(AnimalHomePage), findsOneWidget);
      expect(breaks.offered, 0);
      await back(tester);
      expect(find.byType(AnimalHomePage), findsNothing);
      expect(breaks.offered, 1);
      await close(tester);
    });

    testWidgets('offers none on the way back from the favourites',
        (tester) async {
      await open(tester);
      await tapAndSettle(tester, find.byIcon(Icons.favorite_rounded));
      expect(find.byType(FavoritesPage), findsOneWidget);
      await back(tester);
      expect(find.byType(FavoritesPage), findsNothing);
      expect(breaks.offered, 0);
      await close(tester);
    });

    testWidgets('opens nothing while an ad is about to cover it',
        (tester) async {
      await open(tester);
      await tapAndSettle(tester, place('dog'));
      await back(tester);
      expect(breaks.adOpens, isTrue);
      await tapAndSettle(tester, place('dog'));
      expect(find.byType(StagePage), findsNothing);
      await tapAndSettle(tester, find.byIcon(Icons.favorite_rounded));
      expect(find.byType(FavoritesPage), findsNothing);
      expect(breaks.offered, 1);

      breaks.close();
      await tapAndSettle(tester, place('dog'));
      expect(find.byType(StagePage), findsOneWidget);
      await close(tester);
    });
  });

  group('the list of all animals', () {
    final dog = find.descendant(
        of: find.byType(GridView), matching: find.text('Dog'));

    Future<void> open(WidgetTester tester) => pumpPage(
        tester, const AnimalListPage(),
        language: 'en-US', width: 360, breaks: breaks);

    testWidgets('offers one break on the way back from the stage',
        (tester) async {
      await open(tester);
      await tapAndSettle(tester, dog);
      expect(find.byType(StagePage), findsOneWidget);
      expect(breaks.animals, 1);
      expect(breaks.offered, 0);
      await back(tester);
      expect(find.byType(StagePage), findsNothing);
      expect(breaks.offered, 1);
      await close(tester);
    });

    testWidgets('opens nothing while an ad is about to cover it',
        (tester) async {
      await open(tester);
      await tapAndSettle(tester, dog);
      await back(tester);
      expect(breaks.adOpens, isTrue);
      await tapAndSettle(tester, dog);
      expect(find.byType(StagePage), findsNothing);
      expect(breaks.offered, 1);

      breaks.close();
      await tapAndSettle(tester, dog);
      expect(find.byType(StagePage), findsOneWidget);
      await close(tester);
    });
  });

  final card = find.byType(RoundCard);

  /// The card is up, [stays] behind it, and the ad comes only after the finger
  /// has rested; then nothing more is needed to get [there].
  Future<void> cardThenAd(WidgetTester tester,
      {required Finder stays, required Finder there}) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(card, findsOneWidget);
    expect(breaks.offered, 0, reason: 'no ad under the finger');
    // The same finger once more, where the button was.
    await tester.tapAt(tester.getCenter(card));
    await tester.pump(const Duration(milliseconds: 500));
    expect(breaks.offered, 0);
    expect(there, findsNothing);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(breaks.offered, 1);
    expect(card, findsOneWidget, reason: 'it stays below the ad');
    breaks.waiting = false;
    breaks.close();
    await settle(tester);
    expect(card, findsNothing);
    expect(stays, findsNothing);
    expect(there, findsOneWidget);
    expect(breaks.offered, 1);
  }

  group('the quiz', () {
    Future<QuizHarness> open(WidgetTester tester) =>
        QuizHarness.pump(tester, breaks: breaks);

    testWidgets('offers one break on the way home, not before', (tester) async {
      final quiz = await open(tester);
      await quiz.finishQuiz(right: 3);
      expect(breaks.offered, 0);
      await tester.tap(find.text('finish'.tr()));
      await tester.pump(const Duration(seconds: 1));
      expect(breaks.offered, 1);
      breaks.close();
      await settle(tester);
      expect(find.byType(QuizPage), findsNothing);
      expect(breaks.offered, 1);
      await quiz.close();
    });

    for (final byButton in [true, false]) {
      testWidgets(
          'an ad on the way home comes behind the card of a break, '
          '${byButton ? 'after the button' : 'after going back'}',
          (tester) async {
        breaks.waiting = true;
        final quiz = await open(tester);
        await quiz.finishQuiz(right: 3);
        byButton
            ? await quiz.tapText('finish'.tr())
            : await tester.binding.handlePopRoute();
        expect(quiz.quiz.scores, hasLength(1), reason: 'saved before the ad');
        await cardThenAd(tester,
            stays: find.byType(QuizPage), there: find.text('home'));
        await quiz.close();
      });
    }

    testWidgets('an ad before the next quiz comes behind the card, too',
        (tester) async {
      breaks.waiting = true;
      final quiz = await open(tester);
      await quiz.finishQuiz(right: 3);
      final last = quiz.questions;
      await quiz.tapText('play_again'.tr());
      final first = find.text('quiz_progress.question_progress'
          .tr(namedArgs: {'current': '1', 'total': '5'}));
      await cardThenAd(tester,
          stays: find.text('finish'.tr()), there: first);
      expect(quiz.questions, isNot(same(last)));
      await quiz.close();
    });

    testWidgets('who never rests goes on without an ad', (tester) async {
      breaks.waiting = true;
      final quiz = await open(tester);
      await quiz.finishQuiz(right: 3);
      await quiz.tapText('finish'.tr());
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 300));
        if (card.evaluate().isNotEmpty) await tester.tapAt(const Offset(200, 400));
      }
      await settle(tester);
      expect(breaks.offered, 0);
      expect(card, findsNothing);
      expect(find.text('home'), findsOneWidget);
      await quiz.close();
    });

    testWidgets('without an ad there is no card', (tester) async {
      breaks = FakeAdBreaks();
      final quiz = await open(tester);
      await quiz.finishQuiz(right: 3);
      await quiz.tapText('finish'.tr());
      await tester.pump(const Duration(milliseconds: 100));
      expect(card, findsNothing);
      await settle(tester);
      expect(find.text('home'), findsOneWidget);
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
      await tester.pump(AfterRest.rest);
      await tester.pump();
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
      breaks.close();
      await settle(tester);
      expect(find.byType(SoundGuessGamePage), findsNothing);
      expect(breaks.offered, 1);
      await close(tester);
    });

    for (final byButton in [true, false]) {
      testWidgets(
          'an ad on the way home comes behind the card of a break, '
          '${byButton ? 'after the button' : 'after going back'}',
          (tester) async {
        await open(tester);
        await lose(tester);
        breaks.waiting = true;
        byButton
            ? await tester.tap(find.text('sound_guess_go_home'.tr()))
            : await tester.binding.handlePopRoute();
        await cardThenAd(tester,
            stays: find.byType(SoundGuessGamePage), there: find.text('open'));
        await close(tester);
      });
    }

    testWidgets('an ad before the next game comes behind the card, too',
        (tester) async {
      await open(tester);
      await lose(tester);
      final played = audio.started.length;
      breaks.waiting = true;
      await tester.tap(find.text('play_again'.tr()));
      await settle(tester);
      expect(card, findsOneWidget);
      expect(audio.started, hasLength(played), reason: 'silent on the card');
      breaks.waiting = false;
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(card, findsNothing);
      expect(game.isGameOver, isFalse);
      expect(audio.started.length, greaterThan(played));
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
