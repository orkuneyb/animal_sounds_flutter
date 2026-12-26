import 'dart:io';
import 'dart:math';

import 'package:animal_sounds_flutter/games/quiz_parts.dart';
import 'package:animal_sounds_flutter/models/coloring_data.dart';
import 'package:animal_sounds_flutter/models/quiz_question.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/pages/coloring_page.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/daily_discovery_page.dart';
import 'package:animal_sounds_flutter/pages/gallery_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/pages/remove_ads_page.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/pages/weekly_challenge_page.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/coloring_provider.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/repositories/quiz_repository.dart';
import 'package:animal_sounds_flutter/widgets/rewarded_ad_button.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:provider/provider.dart';

import 'fakes/fake_purchase_store.dart';
import 'moment.dart';
import 'window_moments.dart';

export 'moment.dart';

/// All of them. moments_look_test.dart looks at each, and
/// tool/screens_moments.dart takes its picture.
final moments = <Moment>[
  ...windowMoments,
  Moment('quiz-sound', QuizPage.new, (tester) => _ask(tester, _aboutSound)),
  Moment('quiz-wrong', QuizPage.new, (tester) async {
    final questions = await _ask(tester, (q) => !_aboutSound(q));
    await _answer(tester, questions.first, well: false);
  }),
  Moment('quiz-hint', QuizPage.new, (tester) async {
    await _ask(tester, (q) => !_aboutSound(q));
    await tapOn(tester, find.text('premium_hint'.tr()));
  }, ads: false),
  for (final right in [2, 5])
    Moment('quiz-results-$right', QuizPage.new,
        (tester) => _finish(tester, right: right)),
  Moment('quiz-doubled', QuizPage.new, (tester) async {
    await _finish(tester, right: 5);
    await tapOn(tester, find.text('premium_double_score'.tr()));
    await passTime(tester, 45);
  }, ads: false),
  Moment('sound-right', SoundGuessGamePage.new, (tester) async {
    await passTime(tester);
    await _guess(tester, well: true);
  }),
  Moment('sound-over', SoundGuessGamePage.new, (tester) async {
    await passTime(tester);
    for (var i = 0; i < 9; i++) {
      await _guess(tester, well: true);
      await passTime(tester, 12);
    }
    await _guess(tester, well: false);
    await passTime(tester);
  }),
  Moment('compare-chooser', ComparePage.new,
      (tester) => tapOn(tester, find.text('compare_select'.tr()).first)),
  Moment('compare-two', ComparePage.new, (tester) async {
    await _choose(tester, 'mouse');
    await _choose(tester, 'elephant');
    await passTime(tester, 12);
  }),
  Moment('paint-eraser', _paintingPage, (tester) async {
    await _paint(tester);
    await tapOn(tester, find.byTooltip('eraser'.tr()));
  }),
  Moment('paint-white', _paintingPage, (tester) async {
    await _paint(tester);
    await tapOn(tester, find.bySemanticsLabel('10 / 12'));
  }),
  Moment('paint-clear', _paintingPage, (tester) async {
    await _paint(tester);
    await tapOn(tester, find.byTooltip('clear_all'.tr()));
  }),
  Moment('paint-leave', _paintingPage, (tester) async {
    await _paint(tester);
    await tapOn(tester, find.byTooltip('back'.tr()));
  }),
  Moment('gallery-full', GalleryPage.new, _hangPaintings),
  Moment('gallery-large', GalleryPage.new, (tester) async {
    await _hangPaintings(tester);
    await tapOn(tester, find.text('lion'.tr()));
  }),
  Moment('gallery-delete', GalleryPage.new, (tester) async {
    await _hangPaintings(tester);
    await tester.longPress(find.text('lion'.tr()));
    await passTime(tester);
  }),
  Moment('badges-some', AchievementsPage.new, (tester) async {
    final badges = tester
        .element(find.byType(AchievementsPage))
        .read<AchievementProvider>();
    await badges.checkAndUnlock('first_sound');
    await badges.setProgress('sound_explorer', 7);
    await passTime(tester);
  }),
  Moment('badges-hint', AchievementsPage.new,
      (tester) => tapOn(tester, find.byType(RewardedAdButton).first),
      ads: false),
  Moment('week-done', WeeklyChallengePage.new, (tester) async {
    final week = tester
        .element(find.byType(WeeklyChallengePage))
        .read<ChallengeProvider>();
    for (final challenge in week.challenges) {
      challenge.progress = challenge.target;
    }
    tester.element(find.byType(PaperPage)).markNeedsBuild();
    // ignore: invalid_use_of_protected_member
    week.notifyListeners();
    await passTime(tester, 10);
  }),
  Moment('day-open', DailyDiscoveryPage.new, (tester) => passTime(tester, 12),
      saved: const {'first_launch': false}),
  Moment('settings-reminder', SettingsPage.new, (tester) async {
    await tapOn(tester, find.byType(Switch).first);
  }),
  Moment('settings-time', SettingsPage.new, (tester) async {
    await tapOn(tester, find.byType(Switch).first);
    await tapOn(tester, find.text('reminder_time'.tr()));
  }),
  Moment('parents-new', ParentDashboardPage.new, passTime,
      saved: const {'first_launch': false}),
  Moment('parents-reset', ParentDashboardPage.new,
      (tester) => tapOn(tester, find.text('dashboard_reset_stats'.tr()))),
  Moment('buy-price', RemoveAdsPage.new, _openShop, store: _shop),
  Moment('buy-waiting', RemoveAdsPage.new, (tester) async {
    (await _openShop(tester)).emit([
      ownedPurchase(status: PurchaseStatus.pending),
    ]);
    await passTime(tester);
  }, store: _shop),
  Moment('buy-failed', RemoveAdsPage.new, (tester) async {
    (await _openShop(tester)).emit([
      ownedPurchase(status: PurchaseStatus.error),
    ]);
    await passTime(tester);
  }, store: _shop),
  Moment('buy-nothing-found', RemoveAdsPage.new, (tester) async {
    await _openShop(tester);
    await tapOn(tester, find.text('restore_purchases'.tr()));
  }, store: _shop),
  Moment('buy-done', RemoveAdsPage.new, passTime, ads: false),
];

late FakePurchaseStore _openedShop;

FakePurchaseStore _shop() =>
    _openedShop = FakePurchaseStore()..product = removeAdsProduct();

/// Waits for the price.
Future<FakePurchaseStore> _openShop(WidgetTester tester) async {
  final purchases =
      tester.element(find.byType(RemoveAdsPage)).read<PurchaseProvider>();
  await tester.runAsync(purchases.initialize);
  await passTime(tester);
  return _openedShop;
}

Widget _paintingPage() => ColoringPage(
    animal: AnimalRepository.animals.firstWhere((a) => a.name == 'lion'));

/// A red wave across the canvas.
Future<void> _paint(WidgetTester tester) async {
  final canvas = tester.getRect(find.byWidgetPredicate(
      (widget) => widget is GestureDetector && widget.onPanStart != null));
  final finger = await tester
      .startGesture(canvas.centerLeft + Offset(canvas.width * .2, 0));
  for (var i = 1; i <= 24; i++) {
    await finger.moveTo(canvas.centerLeft +
        Offset(canvas.width * (.2 + i * .025),
            sin(i / 3) * canvas.height * .25));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await finger.up();
  await passTime(tester);
}

/// Hangs up paintings that are really files: those are only read outside the
/// clock of the test.
Future<void> _hangPaintings(WidgetTester tester) async {
  final page = tester.element(find.byType(GalleryPage));
  final paintings = [
    for (final name in ['lion', 'sea_turtle', 'african_wild_dog', 'cat'])
      SavedPainting(
        filePath: AnimalRepository.animals
            .firstWhere((animal) => animal.name == name)
            .imagePath,
        animalName: name,
        createdAt: DateTime(2026, 12, 25, 14, 30),
      ),
  ];
  await tester.runAsync(() async {
    // The page finds no folder on this computer, and says so first.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await tester.pump();
    for (final painting in paintings) {
      await precacheImage(FileImage(File(painting.filePath)), page);
    }
    page.read<ColoringProvider>().setPaintingsForTesting(paintings);
    await tester.pump();
    await Future<void>.delayed(const Duration(milliseconds: 100));
  });
  await passTime(tester);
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
    {required bool well}) async {
  // A new question takes no touch at once.
  await passTime(tester, 9);
  await tapOn(
      tester,
      find
          .byWidgetPredicate((widget) =>
              widget is AnswerTile &&
              (widget.text == question.correctAnswer) == well)
          .first);
}

Future<void> _finish(WidgetTester tester, {required int right}) async {
  final questions = await _ask(tester, (q) => !_aboutSound(q));
  for (final (i, question) in questions.indexed) {
    await _answer(tester, question, well: i < right);
    await passTime(tester, 42);
  }
  await passTime(tester, 10);
}

Future<void> _guess(WidgetTester tester, {required bool well}) async {
  final game =
      tester.element(find.byType(SoundGuessGamePage)).read<GameProvider>();
  final animal = game.currentOptions
      .firstWhere((animal) => (animal == game.correctAnimal) == well);
  await passTime(tester, 9);
  await tester.tap(find.text(animal.name.tr()));
  await passTime(tester, 4);
}

Future<void> _choose(WidgetTester tester, String animal) async {
  await tapOn(tester, find.text('compare_select'.tr()).first);
  final animals = find.byType(GridView);
  final name =
      find.descendant(of: animals, matching: find.text(animal.tr()));
  await tester.scrollUntilVisible(name, 200,
      scrollable:
          find.descendant(of: animals, matching: find.byType(Scrollable)));
  await passTime(tester, 5);
  await tester.tap(name);
  await passTime(tester, 5);
}
