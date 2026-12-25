import 'dart:convert';

import 'package:animal_sounds_flutter/main.dart';
import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/pages/gear_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/providers/rating_invite_provider.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:animal_sounds_flutter/widgets/achievement_unlock_dialog.dart';
import 'package:animal_sounds_flutter/widgets/promo_card.dart';
import 'package:animal_sounds_flutter/widgets/rating_invite_card.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'app_pages.dart';
import 'fakes/fake_phone.dart';
import 'layout_harness.dart';
import 'moment.dart';
import 'parent_gate_helper.dart';
import 'today_harness.dart';

/// The windows and cards that come over a page or into it.
final windowMoments = <Moment>[
  Moment('gate', GearPage.new, _openGate),
  Moment('gate-wrong', GearPage.new, (tester) async {
    await _openGate(tester);
    await tester.tap(find.widgetWithText(
        OutlinedButton, '${wrongParentGateAnswer(tester)}'));
    await passTime(tester, 15);
  }),
  Moment('badge-won', AchievementsPage.new, (tester) async {
    final page = tester.element(find.byType(AchievementsPage));
    showAchievementUnlockDialog(
        page,
        page
            .read<AchievementProvider>()
            .achievements
            .firstWhere((badge) => badge.maxProgress > 1));
    await passTime(tester, 10);
  }),
  Moment('rating-today', () => const Scaffold(), (tester) async {
    tester
        .element(find.byType(Scaffold))
        .read<RatingInviteProvider>()
        .finishedSomething();
    await visitToday(tester);
    await _scrollTo(tester, find.byType(RatingInviteCard));
  }, saved: _cards(invited: false)),
  Moment('rating-parents', ParentDashboardPage.new,
      (tester) => _scrollTo(tester, find.byType(RatingInviteCard)),
      saved: _cards(invited: false)),
  Moment('promo', TodayPage.new,
      (tester) => _scrollTo(tester, find.byType(PromoCard)),
      saved: _cards(invited: true)),
  Moment('about', GearPage.new,
      (tester) => tapOn(tester, find.text('about_app'.tr()))),
  Moment('licences', GearPage.new, (tester) async {
    await tapOn(tester, find.text('about_app'.tr()));
    final page = tester.element(find.byType(AboutDialog));
    await tapOn(tester,
        find.text(MaterialLocalizations.of(page).viewLicensesButtonLabel));
    await passTime(tester, 10);
  }),
  Moment('reminder-offer', TodayPage.new, (tester) async {
    MyApp.resetParentAlertForTesting();
    const MyApp().showParentAlert(tester.element(find.byType(TodayPage)));
    await passTime(tester);
  }),
  Moment('link-failed', SettingsPage.new, (tester) async {
    ExternalLinks.setOpenerForTesting((_) async => false);
    addTearDown(() => ExternalLinks.setOpenerForTesting(null));
    await tapOn(tester, find.text('privacy_policy'.tr()));
    await passParentGate(tester);
    await passTime(tester);
  }),
  Moment('record', _stage, _openRecorder),
  Moment('record-refused', _stage, (tester) async {
    FakePhone.microphone(allowed: false);
    await _openRecorder(tester);
    await tapOn(tester, find.text('start_recording'.tr()));
  }),
  Moment('record-running', _stage, _record),
  Moment('record-done', _stage, (tester) async {
    await _record(tester);
    await tapOn(tester, find.text('stop_recording'.tr()));
  }),
  Moment('record-playing', _stage, (tester) async {
    await _record(tester);
    await tapOn(tester, find.text('stop_recording'.tr()));
    await tapOn(tester, find.text('your_voice'.tr()));
  }),
];

Widget _stage() => StagePage(animal: longNamed);

Map<String, Object> _cards({required bool invited}) => {
      ...usedApp,
      'rating_invite': jsonEncode({'daysOpened': 3, 'closed': invited}),
    };

Future<void> _scrollTo(WidgetTester tester, Finder card) async {
  await tester.ensureVisible(card);
  await passTime(tester);
}

Future<void> _openGate(WidgetTester tester) async {
  resetParentGateWait();
  await tapOn(tester, find.text('parent_dashboard'.tr()));
}

Future<void> _openRecorder(WidgetTester tester) =>
    tapOn(tester, find.bySemanticsLabel('you_try'.tr()));

Future<void> _record(WidgetTester tester) async {
  FakePhone.microphone(allowed: true);
  await _openRecorder(tester);
  await tapOn(tester, find.text('start_recording'.tr()));
  await passTime(tester, 32);
}
