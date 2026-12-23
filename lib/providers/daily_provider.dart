import 'dart:convert';
import 'dart:math';

import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/daily_streak.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/utils/daily_animal_cycle.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DailyProvider with ChangeNotifier {
  static const String _streakPrefsKey = 'daily_streak_data';
  static const String _completedDaysPrefsKey = 'daily_completed_days';

  final DateTime Function() _now;
  late final AppLifecycleListener _lifecycle;

  /// Completes once the saved streak is in memory.
  late final Future<void> _ready;

  /// The streak as of the last completed day. Read it through [streak], which
  /// looks at it from today.
  DailyStreak _streak = DailyStreak();
  Set<String> _completedDays = {};
  AchievementProvider? _achievementProvider;

  /// The streak as of today.
  ///
  /// Worked out from the last completed day on every read, so it is right
  /// even when midnight passes while the app stays in memory.
  DailyStreak get streak {
    final last = _streak.lastVisitDate;
    if (last == null) return _streak.copyWith(todayCompleted: false);

    final daysSince = DailyAnimalCycle.dayNumber(_now()) -
        DailyAnimalCycle.dayNumber(last);
    if (daysSince == 0) return _streak.copyWith(todayCompleted: true);
    // Yesterday was the last visit, streak continues but today not yet done
    if (daysSince == 1) return _streak.copyWith(todayCompleted: false);
    // Missed days, reset streak
    return _streak.copyWith(currentStreak: 0, todayCompleted: false);
  }

  int get currentStreak => streak.currentStreak;
  int get longestStreak => _streak.longestStreak;
  int get totalDays => _streak.totalDays;
  bool get isTodayCompleted => streak.todayCompleted;

  /// [clock] replaces the device clock in tests.
  DailyProvider({DateTime Function()? clock}) : _now = clock ?? DateTime.now {
    _ready = _init();
    // The app may come back on another day than it was left.
    _lifecycle = AppLifecycleListener(onResume: notifyListeners);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Sets the achievement provider for integration.
  void setAchievementProvider(AchievementProvider provider) {
    _achievementProvider = provider;
  }

  Future<void> _init() async {
    await _loadFromPrefs();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Daily animal (deterministic based on date)
  // ---------------------------------------------------------------------------

  /// Returns today's animal from a shuffled cycle so that every animal
  /// appears once per cycle (one cycle = as many days as there are animals)
  /// and no animal repeats on consecutive days.
  Animal getDailyAnimal() {
    final animals = AnimalRepository.animals;
    final index = DailyAnimalCycle(animals.length)
        .indexForDay(DailyAnimalCycle.dayNumber(_now()));
    return animals[index];
  }

  /// Returns a random fun fact for today's animal using the same date seed.
  String getDailyFunFact() {
    final animal = getDailyAnimal();
    if (animal.funFacts.isEmpty) return '';
    final now = _now();
    final seed = now.year * 10000 + now.month * 100 + now.day + 42;
    final random = Random(seed);
    return animal.funFacts[random.nextInt(animal.funFacts.length)];
  }

  // ---------------------------------------------------------------------------
  // Streak management
  // ---------------------------------------------------------------------------

  /// Marks today as completed and updates streak.
  Future<void> completeDailyDiscovery() async {
    await _ready;
    final before = streak;
    if (before.todayCompleted) return;

    final now = _now();
    _completedDays.add(_dateKey(now));

    final newStreak = before.currentStreak + 1;
    final newLongest = max(newStreak, before.longestStreak);

    _streak = before.copyWith(
      currentStreak: newStreak,
      longestStreak: newLongest,
      totalDays: before.totalDays + 1,
      lastVisitDate: now,
      todayCompleted: true,
    );

    await _saveToPrefs();
    notifyListeners();

    // Trigger streak achievements
    _checkStreakAchievements();
    AnalyticsService().dailyDiscoveryCompleted(_streak.currentStreak);
  }

  /// Returns the completion status of the last [days] days.
  /// Each entry is a map with 'date', 'completed', and 'isToday'.
  List<Map<String, dynamic>> getStreakCalendar(int days) {
    final now = _now();
    final List<Map<String, dynamic>> calendar = [];

    for (int i = days - 1; i >= 0; i--) {
      final date = DateTime(now.year, now.month, now.day - i);
      final key = _dateKey(date);
      calendar.add({
        'date': date,
        'completed': _completedDays.contains(key),
        'isToday': i == 0,
      });
    }

    return calendar;
  }

  void _checkStreakAchievements() {
    if (_achievementProvider == null) return;

    // The streak length is the progress; adding it each day would unlock
    // the 7-day badge on day 4.
    _achievementProvider!.setProgress('week_streak', _streak.currentStreak);
    _achievementProvider!.setProgress('month_streak', _streak.currentStreak);
  }

  // ---------------------------------------------------------------------------
  // Persistence
  // ---------------------------------------------------------------------------

  String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();

    // Load streak
    final streakJson = prefs.getString(_streakPrefsKey);
    if (streakJson != null) {
      try {
        _streak = DailyStreak.fromJson(
          jsonDecode(streakJson) as Map<String, dynamic>,
        );
      } catch (_) {
        _streak = DailyStreak();
      }
    }

    // Load completed days set
    final daysJson = prefs.getString(_completedDaysPrefsKey);
    if (daysJson != null) {
      try {
        final List<dynamic> daysList = jsonDecode(daysJson) as List<dynamic>;
        _completedDays = daysList.map((e) => e as String).toSet();
      } catch (_) {
        _completedDays = {};
      }
    }
  }

  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_streakPrefsKey, jsonEncode(_streak.toJson()));
    await prefs.setString(
      _completedDaysPrefsKey,
      jsonEncode(_completedDays.toList()),
    );
  }
}
