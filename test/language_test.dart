import 'package:animal_sounds_flutter/pages/front_page.dart';
import 'package:animal_sounds_flutter/pages/language_page.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/services/app_language.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fakes.dart';
import 'fakes/fake_phone.dart';
import 'layout_harness.dart';
import 'parent_gate_helper.dart';

/// The choice of a language in the settings.
void main() {
  setUpAll(loadAppFonts);
  late FakeAudio audio;
  setUp(() {
    FakePhone.install();
    audio = FakeAudio.install();
    resetParentGateWait();
  });

  Future<void> open(WidgetTester tester, Widget page,
          {String language = 'en-US', Map<String, Object>? saved}) =>
      pumpPage(tester, page,
          language: language,
          width: 411,
          height: 1800,
          devicePixelRatio: 1,
          saved: saved,
          allLanguages: true);

  /// The clock of the test stands still in between, so nothing settles.
  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  Future<void> choose(WidgetTester tester, String name) async {
    await tester.tap(find.text(name).last);
    await wait(tester);
  }

  Future<String?> kept() async =>
      (await SharedPreferences.getInstance()).getString('locale');

  /// The rows whose sign is filled.
  int chosen(WidgetTester tester) => tester
      .widgetList(find.byIcon(Icons.radio_button_checked_rounded))
      .length;

  testWidgets('is behind the gate and shows every language by its own name',
      (tester) async {
    await open(tester, const SettingsPage());
    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.language_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(LanguagePage), findsNothing);
    await passParentGate(tester);
    for (final name in const [
      'Türkçe', 'English', 'Deutsch', 'Español', 'Português', //
      'Русский', 'العربية', 'हिन्दी',
    ]) {
      expect(find.widgetWithText(ListTile, name), findsWidgets, reason: name);
    }
    expect(find.text("Phone's language"), findsOneWidget);
    expect(AppLanguage.names, hasLength(languages.length));
    // Nobody has chosen yet: the app follows the phone.
    expect(chosen(tester), 1);
    expect(
        find.descendant(
            of: find.widgetWithText(ListTile, "Phone's language"),
            matching: find.byIcon(Icons.radio_button_checked_rounded)),
        findsOneWidget);
    await close(tester);
  });

  testWidgets('is spoken at once by every open page, and kept', (tester) async {
    await open(tester, const SettingsPage());
    await tester.tap(find.byIcon(Icons.language_rounded));
    await tester.pumpAndSettle();
    await passParentGate(tester);
    await choose(tester, 'العربية');
    expect(find.text('لغة الهاتف'), findsOneWidget);
    expect(find.text("Phone's language"), findsNothing);
    expect(Directionality.of(tester.element(find.byType(LanguagePage))),
        TextDirection.rtl);
    expect(chosen(tester), 1);
    expect(await kept(), 'ar_SA');

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await wait(tester);
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    expect(find.text('Say the names'), findsNothing);
    await close(tester);
  });

  testWidgets('reaches the page of the animals below, and the voice',
      (tester) async {
    await open(tester, const FrontPage());
    expect(find.text('Dog'), findsOneWidget);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
        MaterialPageRoute<void>(builder: (_) => const LanguagePage()));
    await wait(tester);
    await choose(tester, 'Türkçe');
    navigator.pop();
    await wait(tester);
    expect(find.text('Köpek'), findsOneWidget);
    expect(find.text('Dog'), findsNothing);
    expect(find.text('Hayvanlar'), findsOneWidget);
    expect(find.text('Animals'), findsNothing);

    await tester.tap(find.text('Köpek'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    audio.finish();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(audio.spoken, ['Köpek']);
    expect(audio.spokenIn, ['tr']);
    expect(audio.byDevice, 0, reason: 'Turkish is recorded');
    await close(tester);
  });

  testWidgets('goes back to the language of the phone', (tester) async {
    await open(tester, const LanguagePage(), language: 'de-DE');
    await choose(tester, 'Русский');
    expect(await kept(), 'ru_RU');
    expect(find.text('Язык телефона'), findsOneWidget);
    await choose(tester, 'Язык телефона');
    expect(await kept(), isNull);
    expect(chosen(tester), 1);
    final context = tester.element(find.byType(LanguagePage));
    expect(context.locale, AppLanguage.ofPhone(context));
    expect(find.text('phone_language'.tr()), findsOneWidget);
    await close(tester);
  });

  testWidgets('writes the reminders anew', (tester) async {
    await open(tester, const LanguagePage(), saved: {
      'notification_daily_enabled': true,
      'notification_daily_hour': 9,
      'notification_daily_minute': 30,
    });
    FakePhone.asked.clear();
    await choose(tester, 'Türkçe');
    final planned =
        FakePhone.asked.where((call) => call.method == 'zonedSchedule');
    expect(planned, hasLength(1));
    final reminder = planned.single.arguments as Map;
    expect(reminder['body'], 'daily_reminder_body'.tr());
    expect(reminder['title'], 'Hayvan Sesleri');
    await close(tester);
  });
}
