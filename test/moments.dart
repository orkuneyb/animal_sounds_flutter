import 'package:animal_sounds_flutter/games/quiz_parts.dart';
import 'package:animal_sounds_flutter/models/quiz_question.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/repositories/quiz_repository.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// What a page shows only after something was done on it: an answer, a result,
/// a window. [reach] gets there from the fresh page.
class Moment {
  const Moment(this.name, this.page, this.reach, {this.ads = true});

  final String name;
  final Widget Function() page;
  final Future<void> Function(WidgetTester tester) reach;

  /// False for those who removed the ads.
  final bool ads;
}

/// All of them. moments_look_test.dart looks at each, and
/// tool/screens_moments.dart takes its picture.
final moments = <Moment>[
  Moment('quiz-sound', QuizPage.new, (tester) => _ask(tester, _aboutSound)),
  Moment('quiz-wrong', QuizPage.new, (tester) async {
    final questions = await _ask(tester, (q) => !_aboutSound(q));
    await _answer(tester, questions.first, well: false);
  }),
  Moment('quiz-hint', QuizPage.new, (tester) async {
    await _ask(tester, (q) => !_aboutSound(q));
    await _tap(tester, find.text('premium_hint'.tr()));
  }, ads: false),
  for (final right in [2, 5])
    Moment('quiz-results-$right', QuizPage.new,
        (tester) => _finish(tester, right: right)),
  Moment('quiz-doubled', QuizPage.new, (tester) async {
    await _finish(tester, right: 5);
    await _tap(tester, find.text('premium_double_score'.tr()));
    await _wait(tester, 45);
  }, ads: false),
  Moment('sound-right', SoundGuessGamePage.new, (tester) async {
    await _wait(tester);
    await _guess(tester, well: true);
  }),
  Moment('sound-over', SoundGuessGamePage.new, (tester) async {
    await _wait(tester);
    for (var i = 0; i < 9; i++) {
      await _guess(tester, well: true);
      await _wait(tester, 12);
    }
    await _guess(tester, well: false);
    await _wait(tester);
  }),
  Moment('compare-chooser', ComparePage.new,
      (tester) => _tap(tester, find.text('compare_select'.tr()).first)),
  Moment('compare-two', ComparePage.new, (tester) async {
    await _choose(tester, 'mouse');
    await _choose(tester, 'elephant');
    await _wait(tester, 12);
  }),
];

Future<void> _wait(WidgetTester tester, [int tenths = 6]) async {
  for (var i = 0; i < tenths; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what);
  await _wait(tester, 4);
  await tester.tapAt(tester.getCenter(what));
  await _wait(tester);
}

/// Puts the questions that fit [which] into the quiz.
Future<List<QuizQuestion>> _ask(
    WidgetTester tester, bool Function(QuizQuestion) which) async {
  final page = find.byType(QuizPage);
  final questions = QuizRepository.allQuestions().where(which).take(5).toList();
  (tester.state(page) as dynamic).questions = questions;
  tester.element(page).markNeedsBuild();
  await tester.pump();
  return questions;
}

bool _aboutSound(QuizQuestion q) =>
    q.question == 'quiz_questions.which_animal_sound'.tr();

Future<void> _answer(WidgetTester tester, QuizQuestion question,
        {required bool well}) =>
    _tap(
        tester,
        find
            .byWidgetPredicate((widget) =>
                widget is AnswerTile &&
                (widget.text == question.correctAnswer) == well)
            .first);

Future<void> _finish(WidgetTester tester, {required int right}) async {
  final questions = await _ask(tester, (q) => !_aboutSound(q));
  for (final (i, question) in questions.indexed) {
    await _answer(tester, question, well: i < right);
    await _wait(tester, 42);
  }
  await _wait(tester, 10);
}

Future<void> _guess(WidgetTester tester, {required bool well}) async {
  final game =
      tester.element(find.byType(SoundGuessGamePage)).read<GameProvider>();
  final animal = game.currentOptions
      .firstWhere((animal) => (animal == game.correctAnimal) == well);
  await tester.tap(find.text(animal.name.tr()));
  await _wait(tester, 4);
}

Future<void> _choose(WidgetTester tester, String animal) async {
  await _tap(tester, find.text('compare_select'.tr()).first);
  final animals = find.byType(GridView);
  final name =
      find.descendant(of: animals, matching: find.text(animal.tr()));
  await tester.scrollUntilVisible(name, 200,
      scrollable:
          find.descendant(of: animals, matching: find.byType(Scrollable)));
  await _wait(tester, 5);
  await tester.tap(name);
  await _wait(tester, 5);
}
