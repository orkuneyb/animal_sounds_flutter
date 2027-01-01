import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/providers/daily_provider.dart';
import 'package:animal_sounds_flutter/services/notification_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_local_notifications_platform_interface/flutter_local_notifications_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  late List<MethodCall> calls;

  setUp(() {
    // The test host is not Android, so the plugin does not pick its platform
    // implementation by itself.
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'initialize') return true;
      return null;
    });
  });

  tearDown(() {
    NotificationService().clock = DateTime.now;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  List<int> idsOf(String method) => calls
      .where((c) => c.method == method)
      .map((c) => (c.arguments as Map)['id'] as int)
      .toList();

  test('rescheduleEnabledReminders cancels reminders that are not enabled', () async {
    // A 1.3.0 user could end up with an alarm set but the cache write failed;
    // startup must clear such stray alarms so they never fire with bad data.
    SharedPreferences.setMockInitialValues({
      'notification_daily_enabled': false,
      'notification_streak_enabled': false,
    });

    await NotificationService().rescheduleEnabledReminders();

    expect(idsOf('cancel'), containsAll([1001, 1002]));
    expect(idsOf('zonedSchedule'), isEmpty);
  });

  test('rescheduleEnabledReminders schedules enabled reminders and cancels the rest',
      () async {
    SharedPreferences.setMockInitialValues({
      'notification_daily_enabled': true,
      'notification_daily_hour': 18,
      'notification_daily_minute': 0,
      'notification_streak_enabled': false,
    });

    await NotificationService().rescheduleEnabledReminders();

    expect(idsOf('zonedSchedule'), [1001]);
    expect(idsOf('cancel'), [1002]);
  });

  test('a reminder shows the paw, not an empty ring', () async {
    // Android draws only the outline of this picture: the launcher icon, which
    // fills its whole circle, became a ring.
    SharedPreferences.setMockInitialValues({
      'notification_daily_enabled': true,
      'notification_streak_enabled': true,
      'daily_streak_data': jsonEncode({
        'currentStreak': 1,
        'lastVisitDate': DateTime.now().toIso8601String(),
      }),
    });

    await NotificationService().rescheduleEnabledReminders();

    final icons = [
      for (final call in calls.where((c) => c.method == 'zonedSchedule'))
        ((call.arguments as Map)['platformSpecifics'] as Map)['icon'],
    ];
    expect(icons, ['@drawable/ic_reminder', '@drawable/ic_reminder']);
    expect(File('android/app/src/main/res/drawable/ic_reminder.xml').existsSync(),
        isTrue);
    // Only Dart names it, so the build would throw it away as unused.
    expect(File('android/app/src/main/res/raw/keep.xml').readAsStringSync(),
        contains('@drawable/ic_reminder'));
  });

  group('the reminder of the streak', () {
    /// Every evening planned so far, on the clock of this computer.
    List<DateTime> evenings() => [
          for (final call in calls)
            if (call.method == 'zonedSchedule' &&
                (call.arguments as Map)['id'] == 1002)
              DateTime.parse(
                      '${(call.arguments as Map)['scheduledDateTime']}Z')
                  .toLocal(),
        ];

    Future<void> plan({
      required DateTime now,
      DateTime? lastDone,
      bool enabled = true,
    }) async {
      SharedPreferences.setMockInitialValues({
        'notification_streak_enabled': enabled,
        if (lastDone != null)
          'daily_streak_data': jsonEncode({
            'currentStreak': 4,
            'lastVisitDate': lastDone.toIso8601String(),
          }),
      });
      NotificationService().clock = () => now;
      await NotificationService().rescheduleEnabledReminders();
    }

    test('does not come on an evening when the day is done', () async {
      await plan(
          now: DateTime(2027, 1, 5, 9), lastDone: DateTime(2027, 1, 5, 8));
      expect(evenings(), [DateTime(2027, 1, 6, 20)]);
    });

    test('comes on the evening that would end the streak', () async {
      await plan(
          now: DateTime(2027, 1, 5, 9), lastDone: DateTime(2027, 1, 4, 23, 50));
      expect(evenings(), [DateTime(2027, 1, 5, 20)]);
    });

    test('comes once: the plugin would repeat from today on', () async {
      await plan(
          now: DateTime(2027, 1, 5, 9), lastDone: DateTime(2027, 1, 5, 8));
      final planned = calls.singleWhere((c) => c.method == 'zonedSchedule');
      expect((planned.arguments as Map)['matchDateTimeComponents'], isNull);
    });

    for (final (name, lastDone) in [
      ('the streak is over', DateTime(2027, 1, 3, 12)),
      ('there never was one', null),
      ('it is too late for today', DateTime(2027, 1, 4, 12)),
    ]) {
      test('does not come when $name, and an old one is cancelled', () async {
        final now = DateTime(2027, 1, 5, name.contains('late') ? 21 : 9);
        await plan(now: now, lastDone: lastDone);
        expect(evenings(), isEmpty);
        expect(idsOf('cancel'), contains(1002));
      });
    }

    test('is right on the day the clocks change', () async {
      // 28 March 2027 in most of Europe, 14 March in the USA.
      for (final day in [DateTime(2027, 3, 27), DateTime(2027, 3, 13)]) {
        calls.clear();
        await plan(
            now: day.add(const Duration(hours: 9)),
            lastDone: day.add(const Duration(hours: 8)));
        expect(evenings().single.hour, 20);
        expect(evenings().single.day, day.day + 1);
      }
    });

    test('moves on when the child does the day', () async {
      await plan(
          now: DateTime(2027, 1, 5, 9), lastDone: DateTime(2027, 1, 4, 12));
      final daily = DailyProvider(clock: () => DateTime(2027, 1, 5, 9, 30))
        ..onDayDone = NotificationService().planStreakReminder;
      addTearDown(daily.dispose);
      await daily.completeDailyDiscovery();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(evenings(), [DateTime(2027, 1, 5, 20), DateTime(2027, 1, 6, 20)]);
    });

    test('is not planned while it is switched off', () async {
      await plan(
          now: DateTime(2027, 1, 5, 9),
          lastDone: DateTime(2027, 1, 5, 8),
          enabled: false);
      await NotificationService().planStreakReminder();
      expect(evenings(), isEmpty);
    });

    test('data that cannot be read means no streak', () async {
      SharedPreferences.setMockInitialValues({
        'notification_streak_enabled': true,
        'daily_streak_data': 'no json',
      });
      await NotificationService().rescheduleEnabledReminders();
      expect(evenings(), isEmpty);
    });
  });
}
