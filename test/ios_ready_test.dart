import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/pages/gear_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/ad_units.dart';
import 'package:animal_sounds_flutter/services/audio_recorder_service.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:animal_sounds_flutter/services/name_reader.dart';
import 'package:animal_sounds_flutter/services/notification_service.dart';
import 'package:animal_sounds_flutter/services/sound_focus.dart';
import 'package:animal_sounds_flutter/services/voices.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_local_notifications_platform_interface/flutter_local_notifications_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'quiz_harness.dart';

/// On an iPhone there are no ad units, no App Store page and none of our own
/// platform channels yet. Nothing that needs them may be offered there, and on
/// Android nothing may change.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);
  tearDown(() => AdService().resetEntitlementForTesting());

  const both = TargetPlatformVariant(
      {TargetPlatform.android, TargetPlatform.iOS});
  bool onPhone() => defaultTargetPlatform == TargetPlatform.iOS;
  Matcher androidOnly() => onPhone() ? findsNothing : findsOneWidget;

  Future<void> open(WidgetTester tester, Widget page,
      {bool adsRemoved = false}) async {
    await pumpPage(tester, page,
        language: 'en-US', width: 411, height: 3000, adsRemoved: adsRemoved);
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  /// What a phone answers when nobody listens on our channels: nothing.
  void withoutChannels(WidgetTester tester) {
    for (final name in ['focus', 'voices', 'links', 'recorder']) {
      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
          'com.devork.animalsounds/$name', (_) async => null);
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMessageHandler('com.devork.animalsounds/$name', null));
    }
  }

  group('ads', () {
    testWidgets('are asked for only where there are units', (tester) async {
      final ads = FakeAds.install();
      await open(tester, const AchievementsPage());
      expect(AdUnits.exist, !onPhone());
      expect(await AdService().ensureAdsEnabled(), !onPhone());
      expect(AdService().isRewardedAdReady, !onPhone());
      expect(ads.shown, isEmpty);
      await close(tester);
    }, variant: both);

    testWidgets('a gift needs no ad where there is none', (tester) async {
      final ads = FakeAds.install();
      await open(tester, const AchievementsPage());
      final ad = find.text('watch_ad_achievement_hint'.tr());
      final free = find.text('premium_achievement_hint'.tr());
      expect(ad, androidOnly());
      if (onPhone()) {
        await tester.tap(free);
        await tester.pump(const Duration(seconds: 1));
        expect(ads.shown, isEmpty);
        expect(find.textContaining('Hint:'), findsOneWidget);
      }
      await close(tester);
    }, variant: both);

    testWidgets('nobody is asked to pay for no ads where there are none',
        (tester) async {
      await open(tester, const GearPage());
      expect(find.text('remove_ads'.tr()), androidOnly());
      await open(tester, const SettingsPage());
      expect(find.text('remove_ads'.tr()), androidOnly());
      expect(find.text('restore_purchases'.tr()), androidOnly());
      await close(tester);
    }, variant: both);
  });

  group('links', () {
    testWidgets('to a store page are there only with the page', (tester) async {
      await open(tester, const ParentDashboardPage());
      expect(ExternalLinks.hasStorePage(ExternalLinks.appPackage), !onPhone());
      expect(find.text('rate_app'.tr()), androidOnly());
      expect(find.text('share_app'.tr()), androidOnly());
      expect(find.text('animal_match_name'.tr()), androidOnly());
      expect(find.text('more_apps_title'.tr()), androidOnly());
      // The rest of the parents' panel stays.
      expect(find.text('dashboard_manage_notifications'.tr()), findsOneWidget);
      await close(tester);
    }, variant: both);

    testWidgets('lead to the store of the phone', (tester) async {
      const package = ExternalLinks.appPackage;
      final opened = <String>[];
      ExternalLinks.setOpenerForTesting((url) async {
        opened.add(url);
        return true;
      });
      addTearDown(() => ExternalLinks.setOpenerForTesting(null));
      ExternalLinks.setAppStoreIdsForTesting({package: '1234567890'});
      addTearDown(() => ExternalLinks.setAppStoreIdsForTesting(null));
      await ExternalLinks.openStorePage(package, campaign: 'test');
      expect(
          opened.single,
          onPhone()
              ? 'https://apps.apple.com/app/id1234567890'
              : startsWith('market://details?id=$package'));
    }, variant: both);

    testWidgets('without the channel nothing is thrown', (tester) async {
      withoutChannels(tester);
      expect(await ExternalLinks.open('https://example.com'), isFalse);
    }, variant: both);
  });

  group('our own channels', () {
    testWidgets('no microphone is offered without the recorder',
        (tester) async {
      await open(tester, StagePage(animal: AnimalRepository.animals.first));
      expect(AudioRecorderService.isSupported, !onPhone());
      expect(find.byIcon(Icons.mic_rounded), androidOnly());
      await close(tester);
    }, variant: both);

    testWidgets('without them sounds play and the phone reads', (tester) async {
      final audio = FakeAudio.install();
      withoutChannels(tester);
      Voices.setForTest({});
      expect(await AudioRecorderService().hasPermission(), isFalse);
      SharedPreferences.setMockInitialValues({});
      final focus = await SoundFocus.take(() {});
      expect(focus, isNotNull);
      focus!.leave();
      NameReader().read('Dog', 'en');
      await tester.pump();
      await tester.pump();
      expect(audio.spoken, ['Dog']);
      expect(audio.byDevice, 1);
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
    }, variant: both);

    testWidgets('the panel for the volume is offered where it opens',
        (tester) async {
      await open(tester, const SettingsPage());
      expect(find.text('system_volume'.tr()), androidOnly());
      expect(find.text('app_sound_level'.tr()), findsOneWidget);
      await close(tester);
    }, variant: both);
  });

  group('reminders on iOS', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    late List<MethodCall> calls;
    late bool granted;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      FlutterLocalNotificationsPlatform.instance =
          IOSFlutterLocalNotificationsPlugin();
      NotificationService().resetForTesting();
      calls = [];
      granted = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return switch (call.method) {
          'initialize' => true,
          'requestPermissions' => granted,
          _ => null,
        };
      });
    });
    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      NotificationService().resetForTesting();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('the start of the app asks for no permission', () async {
      SharedPreferences.setMockInitialValues({});
      await NotificationService().rescheduleEnabledReminders();
      final first = calls.firstWhere((call) => call.method == 'initialize');
      final asked = Map<String, Object?>.from(first.arguments as Map);
      for (final right in ['Alert', 'Badge', 'Sound']) {
        expect(asked['request${right}Permission'], isFalse, reason: right);
      }
      expect(calls.map((call) => call.method),
          isNot(contains('requestPermissions')));
    });

    test('a parent who wants a reminder is asked, and the answer counts',
        () async {
      SharedPreferences.setMockInitialValues({});
      for (final answer in [true, false]) {
        granted = answer;
        expect(await NotificationService().requestPermission(), answer);
      }
      expect(calls.where((call) => call.method == 'requestPermissions'),
          hasLength(2));
    });

    test('no more than two reminders wait', () async {
      SharedPreferences.setMockInitialValues({
        'notification_daily_enabled': true,
        'notification_streak_enabled': true,
      });
      await NotificationService().rescheduleEnabledReminders();
      await NotificationService().rescheduleEnabledReminders();
      final ids = {
        for (final call in calls)
          if (call.method == 'zonedSchedule') (call.arguments as Map)['id'],
      };
      expect(ids, {1001, 1002});
    });
  });

  test('the purchase does not need Google Play', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    expect(PurchaseProvider.new, returnsNormally);
  });
}
