import 'dart:io';

import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/pages/daily_discovery_page.dart';
import 'package:animal_sounds_flutter/pages/gallery_page.dart';
import 'package:animal_sounds_flutter/pages/weekly_challenge_page.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/daily_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/widgets/rewarded_ad_button.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// What can be done on the gallery, the badges, the challenges and the page
/// of the day. All of it was written, and passed, before their look changed.
/// The painting page has coloring_page_test.dart.
void main() {
  late FakeAudio audio;
  setUpAll(loadAppFonts);
  setUp(() => audio = FakeAudio.install());

  Future<void> open(WidgetTester tester, Widget page,
          {DateTime Function() clock = DateTime.now,
          Map<String, Object>? saved}) =>
      pumpPage(tester, page,
          language: 'en-US',
          width: 411,
          height: 1400,
          devicePixelRatio: 1,
          clock: clock,
          saved: saved);

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  group('the gallery', () {
    late Directory folder;
    List<File> paintings() =>
        folder.listSync(recursive: true).whereType<File>().toList();

    setUp(() {
      folder = Directory.systemTemp.createTempSync('gallery');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => folder.path,
      );
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'), null);
      folder.deleteSync(recursive: true);
    });

    /// Reads and deletes real files.
    Future<void> waitForFiles(WidgetTester tester) async {
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> openWith(WidgetTester tester, List<String> names) async {
      final picture =
          File(AnimalRepository.animals.first.imagePath).readAsBytesSync();
      for (final (i, name) in names.indexed) {
        File('${folder.path}/paintings/painting_${name}_'
            '${DateTime(2026, 12, 25, 14, 30 + i).millisecondsSinceEpoch}.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(picture);
      }
      await open(tester, const GalleryPage());
      await waitForFiles(tester);
    }

    testWidgets('says so when there is no painting', (tester) async {
      await openWith(tester, []);
      expect(find.text('gallery_empty'.tr()), findsOneWidget);
      expect(find.text('gallery_empty_hint'.tr()), findsOneWidget);
      await close(tester);
    });

    testWidgets('shows a painting large and comes back', (tester) async {
      await openWith(tester, ['lion', 'sea_turtle']);
      expect(find.text('sea_turtle'.tr()), findsOneWidget);
      expect(find.text('25/12/2026 14:30'), findsOneWidget);

      final large = find.byType(InteractiveViewer);
      for (final name in ['lion', 'sea_turtle']) {
        await tester.tap(find.text(name.tr()));
        await wait(tester);
        final picture = tester.widget<Image>(
            find.descendant(of: large, matching: find.byType(Image)));
        expect((picture.image as FileImage).file.path, contains('_${name}_'));
        expect(picture.fit, BoxFit.contain);

        await tester.binding.handlePopRoute();
        await wait(tester);
        expect(large, findsNothing);
      }
      expect(find.text('lion'.tr()), findsOneWidget);
      await close(tester);
    });

    testWidgets('throws a painting away only after a question',
        (tester) async {
      await openWith(tester, ['lion', 'cat']);
      await tester.longPress(find.text('lion'.tr()));
      await wait(tester);
      expect(find.text('delete_painting_message'.tr()), findsOneWidget);
      await tester.tap(find.text('cancel'.tr()));
      await waitForFiles(tester);
      expect(paintings(), hasLength(2));

      await tester.longPress(find.text('lion'.tr()));
      await wait(tester);
      await tester.tap(find.text('delete'.tr()));
      await waitForFiles(tester);
      expect(paintings().single.path, contains('_cat_'));
      expect(find.text('lion'.tr()), findsNothing);
      expect(find.text('cat'.tr()), findsOneWidget);
      await close(tester);
    });
  });

  group('the badges', () {
    testWidgets('are counted, and a hint tells how to get one',
        (tester) async {
      await open(tester, const AchievementsPage());
      final all = tester
          .element(find.byType(AchievementsPage))
          .read<AchievementProvider>()
          .achievements;
      // The first day counts as soon as the app is opened.
      expect(find.text('1 / ${all.length}'), findsOneWidget);
      final first = all.first;
      expect(find.text(first.title.tr()), findsOneWidget);
      final hint = '${'achievement_hint_prefix'.tr()}'
          '${first.description.tr(args: ['${first.maxProgress}'])}';
      expect(find.text(hint), findsNothing);
      final secrets = find.text('???').evaluate().length;
      expect(secrets, greaterThan(3));

      final buttons = find.byType(RewardedAdButton);
      expect(tester.widget<RewardedAdButton>(buttons.first).placement,
          'achievement_hint');
      await tester.tap(buttons.first);
      await wait(tester);
      expect(find.text(hint), findsOneWidget);
      await close(tester);
    });

    testWidgets('show what they were for once they are there',
        (tester) async {
      await open(tester, const AchievementsPage());
      final badges = tester
          .element(find.byType(AchievementsPage))
          .read<AchievementProvider>();
      final first = badges.achievements.first, second = badges.achievements[1];
      await badges.checkAndUnlock(first.id);
      await badges.setProgress(second.id, 4);
      await wait(tester);
      expect(find.text('2 / ${badges.achievements.length}'), findsOneWidget);
      expect(
          find.text(first.description.tr(args: ['${first.maxProgress}'])),
          findsOneWidget);
      expect(find.text('4/${second.maxProgress}'), findsOneWidget);
      await close(tester);
    });
  });

  group('the challenges of the week', () {
    // A Friday: two full days are left.
    DateTime clock() => DateTime(2026, 12, 25, 12);

    testWidgets('tell what to do and how far it is', (tester) async {
      await open(tester, const WeeklyChallengePage(), clock: clock);
      final week = tester
          .element(find.byType(WeeklyChallengePage))
          .read<ChallengeProvider>();
      expect(
          find.text('weekly_challenges_week'
              .tr(namedArgs: {'number': '${week.currentWeekNumber}'})),
          findsOneWidget);
      expect(
          find.text('weekly_challenges_time_remaining'
              .tr(namedArgs: {'days': '2'})),
          findsOneWidget);
      expect(find.text(week.weeklyProgress), findsOneWidget);
      expect(week.challenges, isNotEmpty);
      for (final challenge in week.challenges) {
        expect(find.text(challenge.titleKey.tr()), findsOneWidget);
        expect(find.text(challenge.descriptionKey.tr()), findsOneWidget);
        expect(find.text('${challenge.progress}/${challenge.target}'),
            findsWidgets);
      }
      expect(find.text('weekly_challenges_congrats'.tr()), findsNothing);
      await close(tester);
    });

    testWidgets('praise when all of them are done', (tester) async {
      await open(tester, const WeeklyChallengePage(), clock: clock);
      final week = tester
          .element(find.byType(WeeklyChallengePage))
          .read<ChallengeProvider>();
      for (final challenge in week.challenges) {
        challenge.progress = challenge.target;
      }
      tester.element(find.byType(WeeklyChallengePage)).markNeedsBuild();
      // ignore: invalid_use_of_protected_member
      week.notifyListeners();
      await wait(tester);
      expect(find.byIcon(Icons.check_rounded),
          findsNWidgets(week.challenges.length));
      expect(find.text('weekly_challenges_all_completed'.tr()), findsOneWidget);
      expect(find.text('weekly_challenges_congrats'.tr()), findsOneWidget);
      await close(tester);
    });
  });

  group('the page of the day', () {
    testWidgets('writes a streak of none, too', (tester) async {
      await open(tester, const DailyDiscoveryPage(), saved: {'x': 1});
      expect(find.text('0 ${'streak_days'.tr()}'), findsOneWidget);
      await close(tester);
    });

    testWidgets('shows the animal and lets the day be ticked off',
        (tester) async {
      await open(tester, const DailyDiscoveryPage(), saved: {'x': 1});
      final daily = tester
          .element(find.byType(DailyDiscoveryPage))
          .read<DailyProvider>();
      expect(find.text('animal_of_the_day'.tr()), findsOneWidget);
      expect(find.text(daily.getDailyAnimal().name.tr()), findsOneWidget);
      expect(find.text(daily.getDailyFunFact().tr()), findsOneWidget);
      expect(daily.isTodayCompleted, isFalse);
      expect(find.text('daily_completed'.tr()), findsNothing);

      final done = find.text('i_learned_today'.tr());
      await tester.ensureVisible(done);
      await tester.pump();
      await tester.tap(done);
      await wait(tester);
      expect(daily.isTodayCompleted, isTrue);
      expect(done, findsNothing);
      expect(find.text('daily_completed'.tr()), findsOneWidget);
      expect(find.text('daily_streak_info'.tr(namedArgs: {'count': '1'})),
          findsOneWidget);
      expect(audio.started, isEmpty);
      await close(tester);
    });
  });
}
