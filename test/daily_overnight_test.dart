import 'dart:convert';

import 'package:animal_sounds_flutter/providers/daily_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The provider loads from SharedPreferences in its constructor.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;

  Future<DailyProvider> open() async {
    final provider = DailyProvider(clock: () => now);
    addTearDown(provider.dispose);
    await settle();
    return provider;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 11, 18, 19);
  });

  test('the next morning is a new day, without a restart', () async {
    final daily = await open();
    await daily.completeDailyDiscovery();
    expect(daily.isTodayCompleted, isTrue);

    now = DateTime(2026, 11, 19, 8);
    expect(daily.isTodayCompleted, isFalse);
    expect(daily.streak.todayCompleted, isFalse);
    expect(daily.currentStreak, 1);

    await daily.completeDailyDiscovery();
    expect(daily.currentStreak, 2);
    expect(daily.totalDays, 2);
  });

  test('a day is counted once', () async {
    final daily = await open();
    await Future.wait(
        [daily.completeDailyDiscovery(), daily.completeDailyDiscovery()]);
    now = DateTime(2026, 11, 18, 23, 59);
    await daily.completeDailyDiscovery();

    expect(daily.currentStreak, 1);
    expect(daily.totalDays, 1);
  });

  test('a missed day ends the streak, without a restart', () async {
    final daily = await open();
    await daily.completeDailyDiscovery();
    now = DateTime(2026, 11, 19, 8);
    await daily.completeDailyDiscovery();

    now = DateTime(2026, 11, 21, 8);
    expect(daily.currentStreak, 0);
    expect(daily.longestStreak, 2);

    await daily.completeDailyDiscovery();
    expect(daily.currentStreak, 1);
  });

  test('the streak survives a restart the next day', () async {
    await (await open()).completeDailyDiscovery();

    now = DateTime(2026, 11, 19, 8);
    final daily = await open();
    expect(daily.currentStreak, 1);
    expect(daily.isTodayCompleted, isFalse);
  });

  test('a saved "done" flag from yesterday is not believed', () async {
    SharedPreferences.setMockInitialValues({
      'daily_streak_data': jsonEncode({
        'currentStreak': 6,
        'longestStreak': 6,
        'totalDays': 6,
        'lastVisitDate': DateTime(2026, 11, 17, 20).toIso8601String(),
        'todayCompleted': true,
      }),
    });
    final daily = await open();
    expect(daily.isTodayCompleted, isFalse);
    expect(daily.currentStreak, 6);
  });

  test('screens are told when the app returns', () async {
    final daily = await open();
    var updates = 0;
    daily.addListener(() => updates++);

    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    expect(updates, 1);
  });

  test('the calendar lists each day once', () async {
    // Clocks change on 25 October 2026 in Europe and 1 November in the US.
    now = DateTime(2026, 11, 3);
    final days = (await open())
        .getStreakCalendar(14)
        .map((entry) => entry['date'] as DateTime)
        .toList();

    expect(days.first, DateTime(2026, 10, 21));
    expect(days.last, DateTime(2026, 11, 3));
    expect(days.toSet(), hasLength(14));
  });
}
