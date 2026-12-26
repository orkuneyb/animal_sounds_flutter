import 'dart:convert';

import 'package:animal_sounds_flutter/album/sticker.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/front_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/gear_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/paint_choice_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/daily_provider.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/providers/quiz_provider.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/notification_service.dart';
import 'package:animal_sounds_flutter/models/challenge_week.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// A phone with 1.7.2 gets 2.0: everything that was saved is still there and
/// still means the same.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);
  tearDown(() => AdService().resetEntitlementForTesting());

  final now = DateTime.now();
  String day(int ago) =>
      DateTime(now.year, now.month, now.day - ago).toIso8601String().split('T').first;

  int indexOf(String name) => AnimalRepository.animals
      .firstWhere((animal) => animal.name == name)
      .index;
  final dog = indexOf('dog'), cat = indexOf('cat');

  /// Every key that 1.7.2 writes, as it writes it. Dog and cat are found.
  Map<String, Object> saved({required bool adsRemoved}) => {
        'animal_discoveries': jsonEncode({
          '$dog': {
            'animalId': dog,
            'soundListened': true,
            'infoVisited': true,
            'discoveredAt': '2026-11-02T10:00:00.000',
          },
          '$cat': {
            'animalId': cat,
            'soundListened': true,
            'infoVisited': true,
            'discoveredAt': '2026-11-03T10:00:00.000',
          },
        }),
        'favorites': jsonEncode([
          {'animalId': dog, 'addedDate': '2026-11-02T10:00:00.000'},
          {'animalId': cat, 'addedDate': '2026-11-03T10:00:00.000'},
        ]),
        'achievements_data': jsonEncode([
          {
            'id': 'first_quiz',
            'isUnlocked': true,
            'progress': 1,
            'unlockedAt': '2026-11-04T10:00:00.000',
          },
          {'id': 'quiz_champion', 'isUnlocked': false, 'progress': 7},
        ]),
        'daily_streak_data': jsonEncode({
          'currentStreak': 9,
          'longestStreak': 21,
          'totalDays': 40,
          'lastVisitDate': now.toIso8601String(),
          'todayCompleted': true,
        }),
        'daily_completed_days': jsonEncode([day(0), day(1), day(2)]),
        'quiz_stats': jsonEncode(
            {'highestScore': 90, 'totalQuizzes': 12, 'perfectScores': 2}),
        'quiz_scores': jsonEncode([
          {
            'correctAnswers': 9,
            'totalQuestions': 10,
            'dateTime': '2026-12-01T10:00:00.000',
          },
        ]),
        'sound_guess_high_score': 17,
        'stats_sounds_listened': 321,
        'stats_quizzes_completed': 12,
        'stats_info_visited': 44,
        'stats_app_opens': 55,
        'stats_favorite_count': 2,
        'stats_animal_listen_counts': jsonEncode({'$dog': 30, '$cat': 12}),
        'stats_animal_info_counts': jsonEncode({'$dog': 3}),
        'stats_quiz_scores': '[9]',
        'stats_daily_activity': jsonEncode({day(1): 14}),
        'rating_invite': jsonEncode({
          'daysOpened': 3,
          'lastDayOpened': '2026-12-20T00:00:00.000Z',
          'timesShown': 1,
          'lastShown': now.toUtc().toIso8601String(),
          'waitDays': 14,
          'closed': false,
        }),
        'promo_card': jsonEncode({
          'animal_match': {
            'lastShown': now.toUtc().toIso8601String(),
            'closedAt': null,
            'opened': true,
          },
        }),
        'review_last_prompt': 1760000000000,
        'reminder_offer_shown': true,
        'notification_daily_enabled': true,
        'notification_daily_hour': 18,
        'notification_daily_minute': 30,
        'notification_streak_enabled': true,
        'search_history': ['kedi'],
        'animal_sound_level': 0.4,
        'ads_removed': adsRemoved,
        // Google Play did not confirm the purchase once, so far.
        'ads_removed_miss_count': 1,
      };

  Future<Map<String, Object?>> stored() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return {for (final key in prefs.getKeys()) key: prefs.get(key)};
  }

  Map<String, Map<String, dynamic>> badgesIn(Map<String, Object?> record) => {
        for (final badge in jsonDecode(record['achievements_data']! as String)
            as List<dynamic>)
          (badge as Map<String, dynamic>)['id'] as String: badge,
      };

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  }

  for (final adsRemoved in [true, false]) {
    testWidgets(
        'every page opens with the record, and no key changes '
        '(${adsRemoved ? 'without' : 'with'} ads)', (tester) async {
      final record = saved(adsRemoved: adsRemoved);
      for (final page in const <Widget>[
        FrontPage(),
        PaintChoicePage(),
        MapPage(),
        AnimalHomePage(AnimalHome.house),
        AlbumPage(),
        TodayPage(),
        GamesPage(),
        AnimalListPage(),
        GearPage(),
        FavoritesPage(),
        AchievementsPage(),
        QuizStartPage(),
        ParentDashboardPage(),
      ]) {
        await pumpPage(tester, page,
            language: 'tr-TR',
            width: 360,
            saved: record,
            adsRemoved: adsRemoved);
        expect(tester.takeException(), isNull, reason: '$page');
        final after = await stored();
        for (final MapEntry(:key, :value) in record.entries) {
          if (key == 'achievements_data') continue;
          expect(after[key], value, reason: '$page changed $key');
        }
        // What was found is counted again at the start, so a badge may move
        // on. None is lost.
        final badges = badgesIn(after);
        for (final MapEntry(key: id, value: old) in badgesIn(record).entries) {
          final badge = badges[id]!;
          expect(badge['isUnlocked'], old['isUnlocked'], reason: '$page $id');
          expect(badge['progress'], greaterThanOrEqualTo(old['progress'] as int),
              reason: '$page $id');
          expect(badge['unlockedAt'], old['unlockedAt'], reason: '$page $id');
        }
        await close(tester);
        AdService().resetEntitlementForTesting();
      }
    });
  }

  testWidgets('the providers read what was saved', (tester) async {
    await pumpPage(tester, const GearPage(),
        language: 'tr-TR',
        width: 360,
        saved: saved(adsRemoved: true),
        adsRemoved: true);
    final context = tester.element(find.byType(GearPage));
    // They read their record as soon as somebody asks for them.
    context
      ..read<DiscoveryProvider>()
      ..read<FavoritesProvider>()
      ..read<DailyProvider>()
      ..read<UsageStatsProvider>()
      ..read<GameProvider>()
      ..read<AchievementProvider>();
    await tester.pump(const Duration(seconds: 1));
    expect(context.read<PurchaseProvider>().adsRemoved, isTrue);
    expect(context.read<DiscoveryProvider>().discoveredCount, 2);
    expect(context.read<FavoritesProvider>().isFavorite(cat), isTrue);
    expect(context.read<DailyProvider>().currentStreak, 9);
    expect(context.read<UsageStatsProvider>().soundsListened, 321);
    expect(context.read<GameProvider>().highScore, 17);
    final badges = {
      for (final badge in context.read<AchievementProvider>().achievements)
        badge.id: badge,
    };
    expect(badges['first_quiz']!.isUnlocked, isTrue);
    expect(badges['quiz_champion']!.progress, 7);

    final quiz = QuizProvider();
    await tester.pump();
    expect((quiz.highestScore, quiz.totalQuizzes, quiz.perfectScores),
        (90, 12, 2));
    final reminders = NotificationService();
    expect(await reminders.isDailyReminderEnabled(), isTrue);
    expect(await reminders.getDailyReminderTime(),
        const TimeOfDay(hour: 18, minute: 30));
    expect(await reminders.isStreakReminderEnabled(), isTrue);
    await close(tester);
  });

  testWidgets('the challenges of the running week keep their progress',
      (tester) async {
    // What this version makes of a new week, with some of it done.
    await pumpPage(tester, const TodayPage(),
        language: 'tr-TR', width: 360, saved: const {});
    final fresh = tester
        .element(find.byType(TodayPage))
        .read<ChallengeProvider>()
        .challenges;
    final done = [
      for (final challenge in fresh) {...challenge.toJson(), 'progress': 1},
    ];
    await close(tester);

    await pumpPage(tester, const TodayPage(),
        language: 'tr-TR',
        width: 360,
        saved: {
          'weekly_challenges': jsonEncode(done),
          'weekly_challenge_week_key': ChallengeWeek.keyOf(now),
        });
    final kept =
        tester.element(find.byType(TodayPage)).read<ChallengeProvider>();
    expect([for (final challenge in kept.challenges) challenge.id],
        [for (final challenge in fresh) challenge.id]);
    expect([for (final challenge in kept.challenges) challenge.progress],
        everyElement(1));
    await close(tester);
  });

  testWidgets('what was found in 1.7.2 is a sticker', (tester) async {
    await pumpPage(tester, AlbumPage(start: walk.indexOf(AnimalHome.house)),
        language: 'tr-TR', width: 360, saved: saved(adsRemoved: true));
    expect({
      for (final sticker in tester.widgetList<Sticker>(find.byType(Sticker)))
        if (sticker.found) sticker.animal.name,
    }, {
      'dog', 'cat', //
    });
    expect(find.text('2/6'), findsOneWidget);
    await close(tester);
  });
}
