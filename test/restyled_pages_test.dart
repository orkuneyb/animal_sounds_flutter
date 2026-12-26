import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// What can be done on the pages that got the look of 2.0 in phase 6. All of
/// it was written, and passed, before their look changed.
void main() {
  late FakeAudio audio;
  setUpAll(loadAppFonts);
  setUp(() => audio = FakeAudio.install());

  final dog = AnimalRepository.animals.firstWhere((a) => a.name == 'dog');

  Future<void> open(WidgetTester tester, Widget page, {double height = 915}) =>
      pumpPage(tester, page,
          language: 'en-US', width: 411, height: height, devicePixelRatio: 1);

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(what);
    await wait(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  group('the page about an animal', () {
    testWidgets('reads a fact aloud, and a second tap stops it',
        (tester) async {
      await open(tester, AnimalInfoPage(animal: dog));
      final fact = 'dog_fun_fact_1'.tr();
      await tap(tester, find.text(fact));
      expect(audio.spoken, [fact]);
      expect(find.byIcon(Icons.stop_circle_rounded), findsOneWidget);
      await tap(tester, find.text(fact));
      expect(audio.spoken, hasLength(1));
      expect(find.byIcon(Icons.stop_circle_rounded), findsNothing);
      await close(tester);
    });

    testWidgets('puts the animal among the favourites and takes it out',
        (tester) async {
      await open(tester, AnimalInfoPage(animal: dog));
      final favorites = tester
          .element(find.byType(AnimalInfoPage))
          .read<FavoritesProvider>();
      final before = favorites.isFavorite(dog.index);
      Finder heart() => find.byIcon(favorites.isFavorite(dog.index)
          ? Icons.favorite_rounded
          : Icons.favorite_border_rounded);
      await tap(tester, heart());
      expect(favorites.isFavorite(dog.index), !before);
      await tap(tester, heart());
      expect(favorites.isFavorite(dog.index), before);
      await close(tester);
    });

    testWidgets('leads to the comparison', (tester) async {
      await open(tester, AnimalInfoPage(animal: dog));
      await tap(tester, find.byIcon(Icons.compare_arrows_rounded));
      expect(find.byType(ComparePage), findsOneWidget);
      await close(tester);
    });

    testWidgets('keeps the long texts for grown-ups folded away',
        (tester) async {
      await open(tester, AnimalInfoPage(animal: dog), height: 2400);
      expect(find.text(dog.habitat.tr()), findsNothing);
      await tap(tester, find.text('info_more'.tr()));
      for (final text in [
        dog.description,
        dog.size,
        dog.weight,
        dog.lifespan,
        dog.habitat,
        dog.diet,
      ]) {
        expect(find.text(text.tr()), findsWidgets, reason: text);
      }
      await close(tester);
    });
  });

  group('the favourites', () {
    Future<FavoritesProvider> openWith(
        WidgetTester tester, List<String> names) async {
      await open(tester, const FavoritesPage());
      final favorites =
          tester.element(find.byType(FavoritesPage)).read<FavoritesProvider>();
      favorites.clearFavorites();
      for (final animal in AnimalRepository.animals) {
        if (names.contains(animal.name)) favorites.toggleFavorite(animal.index);
      }
      await wait(tester);
      return favorites;
    }

    testWidgets('are left with the heart or by pushing them away',
        (tester) async {
      final favorites = await openWith(tester, ['dog', 'cat', 'cow']);
      expect(favorites.favoriteAnimals, hasLength(3));
      await tap(tester, find.byIcon(Icons.favorite_rounded).first);
      expect(favorites.favoriteAnimals, hasLength(2));
      await tester.fling(find.byType(Dismissible).first,
          const Offset(-300, 0), 2000);
      await wait(tester);
      expect(favorites.favoriteAnimals, hasLength(1));
      await close(tester);
    });

    testWidgets('are read out with what is written on them', (tester) async {
      final semantics = tester.ensureSemantics();
      final favorites = await openWith(tester, ['dog']);
      final dog = favorites.favoriteAnimals.single;
      expect(
          find.bySemanticsLabel(RegExp(
              '${RegExp.escape(dog.name.tr())}.*'
              '${RegExp.escape(dog.description.tr())}',
              dotAll: true)),
          findsOneWidget);
      semantics.dispose();
      await close(tester);
    });

    testWidgets('are only cleared after a question', (tester) async {
      final favorites = await openWith(tester, ['dog', 'cat']);
      final bin = find.byIcon(Icons.delete_outline_rounded);
      await tap(tester, bin);
      await tap(tester, find.text('cancel'.tr()));
      expect(favorites.favoriteAnimals, hasLength(2));
      await tap(tester, bin);
      await tap(tester, find.text('clear'.tr()));
      expect(favorites.favoriteAnimals, isEmpty);
      expect(find.text('no_favorites_yet'.tr()), findsOneWidget);
      expect(bin, findsNothing);
      await close(tester);
    });

    testWidgets('lead to the page about the animal', (tester) async {
      await openWith(tester, ['dog']);
      await tap(tester, find.text('dog'.tr()));
      expect(find.byType(AnimalInfoPage), findsOneWidget);
      await close(tester);
    });
  });

  group('the start of the quiz', () {
    for (final (word, start, page) in const [
      ('mode_quiz_title', 'start_quiz', QuizPage),
      ('mode_sound_guess_title', 'sound_guess_start', SoundGuessGamePage),
    ]) {
      testWidgets('opens $page', (tester) async {
        await open(tester, const QuizStartPage());
        await tap(tester, find.text(word.tr()).last);
        await tap(tester, find.text(start.tr()));
        expect(find.byType(page), findsOneWidget);
        await close(tester);
      });
    }

    testWidgets('reads the name of the game and what it is about',
        (tester) async {
      await open(tester, const QuizStartPage());
      // By itself, and again on a tap.
      await tester.pump(const Duration(seconds: 1));
      expect(audio.spoken, ['quiz_description'.tr()]);
      await tap(tester, find.byIcon(Icons.volume_up_rounded).first);
      expect(audio.spoken, ['quiz_description'.tr(), 'quiz_description'.tr()]);
      expect(find.text('quiz_welcome'.tr()), findsOneWidget);
      expect(find.text('quiz_description'.tr()), findsOneWidget);

      await tap(tester, find.text('mode_sound_guess_title'.tr()).last);
      expect(find.text('sound_guess_description'.tr()), findsOneWidget);
      expect(find.text('quiz_description'.tr()), findsNothing);
      expect(audio.spoken.last, 'sound_guess_description'.tr());
      await close(tester);
    });
  });
}
