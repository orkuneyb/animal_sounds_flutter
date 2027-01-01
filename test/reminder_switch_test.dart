import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_local_notifications_platform_interface/flutter_local_notifications_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// A reminder that Android does not let through must not look switched on.
void main() {
  setUpAll(loadAppFonts);

  const plugin = MethodChannel('dexterous.com/flutter/local_notifications');
  const phone = MethodChannel('com.spencerccf.app_settings/methods');

  /// Whether Android lets notifications through, and what it answers when it
  /// is asked.
  late bool allowed, answer;
  late List<String> planned, opened;

  setUp(() {
    FakeAudio.install();
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
    allowed = answer = true;
    planned = [];
    opened = [];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(plugin, (call) async {
      switch (call.method) {
        case 'initialize':
          return true;
        case 'areNotificationsEnabled':
          return allowed;
        case 'requestNotificationsPermission':
          // Who has the permission is not asked again.
          return allowed = allowed || answer;
        case 'zonedSchedule':
          planned.add('${(call.arguments as Map)['id']}');
      }
      return null;
    });
    messenger.setMockMethodCallHandler(phone, (call) async {
      opened.add('${(call.arguments as Map)['type']}');
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(plugin, null);
      messenger.setMockMethodCallHandler(phone, null);
    });
  });

  Future<void> open(WidgetTester tester,
      {String language = 'en-US', Map<String, Object> saved = const {}}) async {
    await pumpPage(tester, const SettingsPage(),
        language: language, width: 411, height: 2400, saved: saved);
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  Finder switchOf(String title) => find.descendant(
      of: find.ancestor(
          of: find.text(title.tr()), matching: find.byType(ListTile)),
      matching: find.byType(Switch));
  bool isOn(WidgetTester tester, String title) =>
      tester.widget<Switch>(switchOf(title)).value;
  Finder hint() => find.text('notifications_off'.tr());

  Future<bool?> kept(String key) async =>
      (await SharedPreferences.getInstance()).getBool(key);

  for (final (title, key) in [
    ('daily_reminder', 'notification_daily_enabled'),
    ('streak_reminder', 'notification_streak_enabled'),
  ]) {
    testWidgets('$title stays off when the parent refuses, and says why',
        (tester) async {
      allowed = answer = false;
      await open(tester);
      expect(hint(), findsNothing);
      await tester.tap(switchOf(title));
      await tester.pump(const Duration(milliseconds: 300));
      expect(isOn(tester, title), isFalse);
      expect(await kept(key), isNot(isTrue));
      expect(planned, isEmpty);
      expect(hint(), findsOneWidget);

      await tester.tap(hint());
      await tester.pump();
      expect(opened, ['notification']);

      // Allowed there, the reminder the parent wanted goes on by itself.
      allowed = true;
      changeAppState(tester, AppLifecycleState.paused);
      changeAppState(tester, AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 300));
      expect(isOn(tester, title), isTrue);
      expect(await kept(key), isTrue);
      expect(hint(), findsNothing);
      await close(tester);
    });

    testWidgets('$title goes on when the parent agrees', (tester) async {
      allowed = false;
      await open(tester);
      await tester.tap(switchOf(title));
      await tester.pump(const Duration(milliseconds: 300));
      expect(isOn(tester, title), isTrue);
      expect(await kept(key), isTrue);
      expect(hint(), findsNothing);
      await tester.tap(switchOf(title));
      await tester.pump(const Duration(milliseconds: 300));
      expect(isOn(tester, title), isFalse);
      expect(await kept(key), isFalse);
      await close(tester);
    });

    testWidgets('$title that was on shows off once Android refuses',
        (tester) async {
      allowed = false;
      await open(tester, saved: {key: true});
      expect(isOn(tester, title), isFalse);
      expect(hint(), findsOneWidget);
      // The wish is kept: allowed again, it is on again.
      expect(await kept(key), isTrue);
      allowed = true;
      changeAppState(tester, AppLifecycleState.paused);
      changeAppState(tester, AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 300));
      expect(isOn(tester, title), isTrue);
      expect(hint(), findsNothing);
      await close(tester);
    });
  }

  testWidgets('who wants no reminder is not told about notifications',
      (tester) async {
    allowed = false;
    await open(tester);
    expect(hint(), findsNothing);
    await close(tester);
  });

  for (final language in languages) {
    testWidgets('the sentence fits in $language', (tester) async {
      allowed = false;
      for (final width in phoneWidths) {
        for (final scale in textScales) {
          await pumpPage(tester, const SettingsPage(),
              language: language,
              width: width,
              height: 2400,
              textScale: scale,
              saved: {'notification_daily_enabled': true});
          await tester.pump(const Duration(milliseconds: 300));
          expect(hint(), findsOneWidget);
          expect('notifications_off'.tr(), isNot('notifications_off'));
          expect(tester.takeException(), isNull);
        }
      }
      await close(tester);
    });
  }
}
