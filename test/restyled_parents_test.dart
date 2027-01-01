import 'dart:convert';

import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/remove_ads_page.dart';
import 'package:animal_sounds_flutter/nature/paper_rows.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/providers/settings_provider.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_phone.dart';
import 'layout_harness.dart';
import 'parent_gate_helper.dart';

/// What a parent can do on the settings and on the page of the parents. All
/// of it was written, and passed, before their look changed. The purchase has
/// remove_ads_page_test.dart.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakePhone.install);

  Future<void> open(WidgetTester tester, Widget page,
          {Map<String, Object>? saved, bool adsRemoved = true}) =>
      pumpPage(tester, page,
          language: 'en-US',
          width: 411,
          height: 1600,
          devicePixelRatio: 1,
          adsRemoved: adsRemoved,
          saved: saved);

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  group('the settings', () {
    /// All switches but the one for the names of the animals.
    final reminders = find.descendant(
      of: find.byWidgetPredicate((widget) =>
          widget is PaperSwitch && widget.title != 'read_names'.tr()),
      matching: find.byType(Switch),
    );
    testWidgets('set how loud the app is', (tester) async {
      await open(tester, const SettingsPage());
      final settings =
          tester.element(find.byType(SettingsPage)).read<SettingsProvider>();
      final slider = tester.getRect(find.byType(Slider));
      await tester.tapAt(slider.center);
      await tester.pumpAndSettle();
      expect(settings.getAnimalSoundLevel, closeTo(.5, .02));
      expect(find.text('50%'), findsOneWidget);

      await tester.tapAt(slider.centerLeft + const Offset(2, 0));
      await tester.pumpAndSettle();
      expect(settings.getAnimalSoundLevel, 0);
      expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
      await close(tester);
    });

    testWidgets('lead to the volume of the phone', (tester) async {
      await open(tester, const SettingsPage());
      // The page itself has asked whether notifications are allowed.
      FakePhone.asked.clear();
      await tester.tap(find.text('system_volume'.tr()));
      await tester.pumpAndSettle();
      expect(FakePhone.asked.single.arguments.toString(), contains('volume'));
      await close(tester);
    });

    testWidgets('switch the reminders on and off', (tester) async {
      await open(tester, const SettingsPage());
      final prefs = await SharedPreferences.getInstance();
      final switches = reminders;
      expect(switches, findsNWidgets(2));
      for (final (i, key) in [
        'notification_daily_enabled',
        'notification_streak_enabled',
      ].indexed) {
        expect(tester.widget<Switch>(switches.at(i)).value, isFalse);
        FakePhone.asked.clear();
        await tester.tap(switches.at(i));
        await tester.pumpAndSettle();
        expect(tester.widget<Switch>(switches.at(i)).value, isTrue);
        expect(prefs.getBool(key), isTrue);
        expect(
            FakePhone.calls,
            containsAllInOrder(
                ['requestNotificationsPermission', 'zonedSchedule']));

        FakePhone.asked.clear();
        await tester.tap(switches.at(i));
        await tester.pumpAndSettle();
        expect(tester.widget<Switch>(switches.at(i)).value, isFalse);
        expect(prefs.getBool(key), isFalse);
        expect(FakePhone.calls, contains('cancel'));
      }
      await close(tester);
    });

    testWidgets('switch a reminder with the switch only, not with its words',
        (tester) async {
      await open(tester, const SettingsPage());
      FakePhone.asked.clear();
      for (final words in ['daily_reminder', 'streak_reminder']) {
        await tester.tap(find.text(words.tr()));
        await tester.tap(find.text('${words}_desc'.tr()));
        await tester.pumpAndSettle();
      }
      expect(FakePhone.asked, isEmpty, reason: 'no question about a permission');
      for (final it in tester.widgetList<Switch>(reminders)) {
        expect(it.value, isFalse);
      }
      await close(tester);
    });

    testWidgets('leave the title of the time its width in large letters',
        (tester) async {
      await pumpPage(tester, const SettingsPage(),
          language: 'en-US',
          width: 320,
          height: 2400,
          devicePixelRatio: 1,
          textScale: 1.5);
      expect(tester.getSize(find.text('reminder_time'.tr())).width,
          greaterThanOrEqualTo(90));
      await close(tester);
    });

    testWidgets('ask for the time only while the reminder is on',
        (tester) async {
      await open(tester, const SettingsPage());
      final time = find.text('reminder_time'.tr());
      await tester.tap(time);
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsNothing);
      expect(find.text('10:00 AM'), findsOneWidget);

      await tester.tap(reminders.first);
      await tester.pumpAndSettle();
      await tester.tap(time);
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.text('PM'));
      await tester.pumpAndSettle();
      FakePhone.asked.clear();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('10:00 PM'), findsOneWidget);
      expect(FakePhone.calls, contains('zonedSchedule'));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('notification_daily_hour'), 22);
      await close(tester);
    });

    testWidgets('sell the removal of the ads behind the gate, and only to '
        'those who still have them', (tester) async {
      await open(tester, const SettingsPage());
      expect(find.text('remove_ads'.tr()), findsNothing);
      expect(find.text('restore_purchases'.tr()), findsOneWidget);
      await close(tester);

      final events = <String>[];
      AnalyticsService().setBackend(
          (name, parameters) async => events.add('$name $parameters'));
      addTearDown(() => AnalyticsService().setBackend(null));
      await open(tester, const SettingsPage(), adsRemoved: false);
      await tester.tap(find.text('remove_ads'.tr()));
      await tester.pumpAndSettle();
      expect(events, ['remove_ads_offer_shown {source: settings}']);
      expect(find.byType(RemoveAdsPage), findsNothing);
      await passParentGate(tester);
      expect(find.byType(RemoveAdsPage), findsOneWidget);
      await close(tester);
    });

    testWidgets('look for an earlier purchase only behind the gate',
        (tester) async {
      await open(tester, const SettingsPage());
      final row = find.text('restore_purchases'.tr());

      await tester.tap(row);
      await tester.pumpAndSettle();
      await tester.tap(find.text('cancel'.tr()));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(row);
      await tester.pumpAndSettle();
      await passParentGate(tester);
      // The store takes a second.
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SnackBar), findsOneWidget);
      await close(tester);
    });

    testWidgets('tell the version and who made the app', (tester) async {
      await open(tester, const SettingsPage());
      expect(find.text('version'.tr()), findsOneWidget);
      expect(find.text('DevOrk'), findsOneWidget);
      expect(find.text('2.0.0 (18)'), findsOneWidget);
      await close(tester);
    });
  });

  group('the page of the parents', () {
    String day(int ago) {
      final now = DateTime.now();
      final day = DateTime(now.year, now.month, now.day - ago);
      return '${day.year}-${'${day.month}'.padLeft(2, '0')}-'
          '${'${day.day}'.padLeft(2, '0')}';
    }

    final saved = <String, Object>{
      'stats_sounds_listened': 31,
      'stats_quizzes_completed': 7,
      'stats_app_opens': 19,
      'stats_favorite_count': 4,
      'stats_quiz_scores': '[3,4]',
      'stats_animal_listen_counts': jsonEncode({'0': 12, '3': 17, '5': 2}),
      'stats_daily_activity': jsonEncode({day(0): 26, day(2): 13}),
    };

    testWidgets('shows what the child did', (tester) async {
      await open(tester, const ParentDashboardPage(), saved: saved);
      final total = AnimalRepository.animals.length;
      for (final text in [
        '31',
        '7',
        '19',
        '3/$total',
        'dashboard_animals_explored'
            .tr(namedArgs: {'count': '3', 'total': '$total'}),
        'dashboard_quiz_average'.tr(namedArgs: {'score': '3.5'}),
        'dashboard_favorites_count'.tr(namedArgs: {'count': '4'}),
        for (final id in [0, 3, 5]) AnimalRepository.animals[id].name.tr(),
        '12',
        '17',
        // Today and the day before yesterday.
        '26',
        '13',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(find.text('dashboard_no_data'.tr()), findsNothing);
      await close(tester);
    });

    testWidgets('says so when nothing was heard yet', (tester) async {
      await open(tester, const ParentDashboardPage(),
          saved: {'first_launch': false});
      expect(find.text('dashboard_no_data'.tr()), findsOneWidget);
      await close(tester);
    });

    testWidgets('leads to the settings', (tester) async {
      await open(tester, const ParentDashboardPage(), saved: saved);
      final row = find.text('dashboard_manage_notifications'.tr());
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);
      await close(tester);
    });

    testWidgets('forgets the numbers only after a question', (tester) async {
      await open(tester, const ParentDashboardPage(), saved: saved);
      final stats = tester
          .element(find.byType(ParentDashboardPage))
          .read<UsageStatsProvider>();
      final row = find.text('dashboard_reset_stats'.tr());
      for (final (answer, left) in [('cancel', 31), ('clear', 0)]) {
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(find.text('dashboard_reset_confirm_message'.tr()),
            findsOneWidget);
        await tester.tap(find.text(answer.tr()));
        await tester.pumpAndSettle();
        expect(stats.soundsListened, left, reason: answer);
      }
      await close(tester);
    });
  });
}
