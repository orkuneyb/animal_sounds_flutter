import 'package:animal_sounds_flutter/models/daily_streak.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

/// Returns the next time the clock shows [hour]:[minute] on this device,
/// strictly after [now].
DateTime nextLocalInstanceOf(DateTime now, int hour, int minute) {
  final today = DateTime(now.year, now.month, now.day, hour, minute);
  if (today.isAfter(now)) return today;
  return DateTime(now.year, now.month, now.day + 1, hour, minute);
}

/// The evening on which a streak ends unless the child comes back before, as
/// seen from [now]; null when there is no streak to lose, or when that evening
/// is over. [lastDone] is the last day the child did.
DateTime? streakEndsAt(DateTime now, DateTime? lastDone) {
  if (lastDone == null) return null;
  final evening = DateTime(lastDone.year, lastDone.month, lastDone.day + 1, 20);
  return evening.isAfter(now) ? evening : null;
}

/// Whether the first-launch parent dialog should offer the daily reminder.
///
/// Shown once per install (tracked by [offerShown]) and skipped entirely for
/// users who already turned reminders on in Settings.
bool shouldShowReminderOffer({
  required bool offerShown,
  required bool dailyReminderEnabled,
}) =>
    !offerShown && !dailyReminderEnabled;

/// Singleton service for managing local notifications.
///
/// Handles daily reminders ("Gunun hayvani seni bekliyor!") and streak
/// reminders, scheduled against the device's local clock.
class NotificationService {
  NotificationService._internal();

  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() => _instance;

  static const int _dailyReminderId = 1001;
  static const int _streakReminderId = 1002;

  static const String _prefDailyEnabled = 'notification_daily_enabled';
  static const String _prefDailyHour = 'notification_daily_hour';
  static const String _prefDailyMinute = 'notification_daily_minute';
  static const String _prefStreakEnabled = 'notification_streak_enabled';

  /// White on nothing: Android shows only the outline of it.
  static const String _icon = '@drawable/ic_reminder';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// The current time; tests set it.
  @visibleForTesting
  DateTime Function() clock = DateTime.now;

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------

  Future<void> initialize() async {
    if (_initialized) return;

    const androidSettings =
        AndroidInitializationSettings(_icon);

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  // ---------------------------------------------------------------------------
  // Permission request (mainly for iOS / Android 13+)
  // ---------------------------------------------------------------------------

  Future<bool> requestPermission() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      final granted = await androidPlugin.requestNotificationsPermission();
      return granted ?? false;
    }
    // iOS permissions are handled via initialization settings
    return true;
  }

  /// Whether the phone lets the notifications of this app through. A parent can
  /// take that back at any time in the settings of the phone.
  Future<bool> areAllowed() async {
    try {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.areNotificationsEnabled() ??
          true;
    } catch (_) {
      // Nobody to ask: then nothing may say that they are off.
      return true;
    }
  }

  // ---------------------------------------------------------------------------
  // Daily reminder
  // ---------------------------------------------------------------------------

  Future<void> scheduleDailyReminder(TimeOfDay time) async {
    await _ensureInitialized();

    await _plugin.zonedSchedule(
      _dailyReminderId,
      'app_name'.tr(),
      'daily_reminder_body'.tr(),
      _nextInstanceOf(time.hour, time.minute),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          'daily_reminder'.tr(),
          channelDescription: 'Daily animal learning reminder',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          icon: _icon,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    // Persist preferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefDailyEnabled, true);
    await prefs.setInt(_prefDailyHour, time.hour);
    await prefs.setInt(_prefDailyMinute, time.minute);
  }

  Future<void> cancelDailyReminder() async {
    await _ensureInitialized();
    await _plugin.cancel(_dailyReminderId);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefDailyEnabled, false);
  }

  // ---------------------------------------------------------------------------
  // Streak reminder (evening notification)
  // ---------------------------------------------------------------------------

  /// Switches the reminder on.
  Future<void> scheduleStreakReminder() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefStreakEnabled, true);
    await planStreakReminder();
  }

  /// Plans the reminder for the one evening that would end the streak, see
  /// [streakEndsAt]. To be called at every start and whenever the child has
  /// done the day. Does nothing while the reminder is switched off.
  ///
  /// It does not repeat: the plugin would begin with today, also when the day
  /// is done, and after that evening there is no streak left to be saved.
  Future<void> planStreakReminder() async {
    if (!await isStreakReminderEnabled()) return;
    final prefs = await SharedPreferences.getInstance();
    final evening =
        streakEndsAt(clock(), DailyStreak.saved(prefs)?.lastVisitDate);
    await _ensureInitialized();
    if (evening == null) return _plugin.cancel(_streakReminderId);

    await _plugin.zonedSchedule(
      _streakReminderId,
      'app_name'.tr(),
      'streak_reminder_body'.tr(),
      tz.TZDateTime.from(evening, tz.UTC),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'streak_reminder',
          'streak_reminder'.tr(),
          channelDescription: 'Reminder to keep your learning streak alive',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          icon: _icon,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelStreakReminder() async {
    await _ensureInitialized();
    await _plugin.cancel(_streakReminderId);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefStreakEnabled, false);
  }

  // ---------------------------------------------------------------------------
  // Reschedule on app start
  // ---------------------------------------------------------------------------

  /// Re-schedules the reminders the user has enabled so their text follows
  /// the current language and their time follows the device clock, and
  /// cancels the ones that are off so no stray alarm from an older version
  /// can fire with data the plugin can no longer read.
  ///
  /// Must be called after translations are loaded.
  Future<void> rescheduleEnabledReminders() async {
    await _ensureInitialized();
    if (await isDailyReminderEnabled()) {
      await scheduleDailyReminder(await getDailyReminderTime());
    } else {
      await _plugin.cancel(_dailyReminderId);
    }
    if (await isStreakReminderEnabled()) {
      await planStreakReminder();
    } else {
      await _plugin.cancel(_streakReminderId);
    }
  }

  // ---------------------------------------------------------------------------
  // Cancel all
  // ---------------------------------------------------------------------------

  Future<void> cancelAll() async {
    await _ensureInitialized();
    await _plugin.cancelAll();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefDailyEnabled, false);
    await prefs.setBool(_prefStreakEnabled, false);
  }

  // ---------------------------------------------------------------------------
  // Preference getters (for restoring UI state)
  // ---------------------------------------------------------------------------

  Future<bool> isDailyReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefDailyEnabled) ?? false;
  }

  Future<TimeOfDay> getDailyReminderTime() async {
    final prefs = await SharedPreferences.getInstance();
    final hour = prefs.getInt(_prefDailyHour) ?? 10;
    final minute = prefs.getInt(_prefDailyMinute) ?? 0;
    return TimeOfDay(hour: hour, minute: minute);
  }

  Future<bool> isStreakReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefStreakEnabled) ?? false;
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  Future<void> _ensureInitialized() async {
    if (!_initialized) await initialize();
  }

  /// The plugin needs a zoned time; the instant is taken from the device's
  /// local clock, so no timezone database has to be loaded.
  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    return tz.TZDateTime.from(
      nextLocalInstanceOf(clock(), hour, minute),
      tz.UTC,
    );
  }
}
