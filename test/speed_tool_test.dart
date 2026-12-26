import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
// Part of the plugins themselves; only needed to stand in for the phone.
// ignore: depend_on_referenced_packages
import 'package:flutter_local_notifications_platform_interface/flutter_local_notifications_platform_interface.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/types.dart';

import '../tool/speed.dart' as speed;
import 'audio_fakes.dart';

/// The saved records of a phone, which also counts what is written to them.
class _Records extends InMemorySharedPreferencesStore {
  _Records(super.data) : super.withData();

  final List<String> changes = [];

  @override
  Future<bool> setValue(String valueType, String key, Object value) {
    changes.add(key);
    return super.setValue(valueType, key, value);
  }

  @override
  Future<bool> remove(String key) {
    changes.add('remove $key');
    return super.remove(key);
  }

  @override
  Future<bool> clear() {
    changes.add('clear');
    return super.clear();
  }

  @override
  Future<bool> clearWithParameters(ClearParameters parameters) {
    changes.add('clear');
    return super.clearWithParameters(parameters);
  }
}

/// The speed is measured on the phone of a family: what a child has reached
/// there, the paintings and the reminders have to be the same afterwards.
void main() {
  // What a child has on the phone who has used every part of the app.
  final child = <String, Object>{
    'flutter.reminder_offer_shown': true,
    'flutter.ads_removed': false,
    'flutter.favorites':
        '[{"animalId":0,"addedDate":"2026-11-15T23:51:27.011053"}]',
    'flutter.animal_discoveries': jsonEncode({
      '3': {'animalId': 3, 'soundListened': true, 'infoVisited': true},
    }),
    'flutter.sound_guess_high_score': 7,
    'flutter.sound_play_count': 61,
    'flutter.stats_app_opens': 8,
    'flutter.stats_sounds_listened': 61,
    'flutter.notification_daily_enabled': true,
    'flutter.notification_daily_hour': 18,
    'flutter.notification_daily_minute': 0,
  };

  testWidgets('the walk through all pages leaves the phone as it was',
      (tester) async {
    FakeAudio.install();
    final messenger = tester.binding.defaultBinaryMessenger;
    final folder = Directory.systemTemp.createTempSync('speed');
    final painting = File('${folder.path}/paintings/painting_dog_1.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync([1, 2, 3]);
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    messenger.setMockMethodCallHandler(paths, (_) async => folder.path);
    // Android's side of the reminders, as the app finds it on a phone.
    const reminders = MethodChannel('dexterous.com/flutter/local_notifications');
    final asked = <String>[];
    messenger.setMockMethodCallHandler(reminders, (call) async {
      asked.add(call.method);
      return call.method == 'initialize' ? true : null;
    });
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
    final records = _Records(Map.of(child));
    SharedPreferences.resetStatic();
    SharedPreferencesStorePlatform.instance = records;

    final said = <String>[];
    final print = debugPrint;
    debugPrint = (text, {wrapWidth}) => said.add(text ?? '');
    try {
      var done = false;
      unawaited(speed.walk(rounds: 1, linesBetween: 1).then((_) => done = true));
      for (var i = 0; !done && i < 300000; i++) {
        await tester.pump(const Duration(milliseconds: 8));
        // Files are read outside the clock of the test.
        if (i % 40 == 0) {
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        }
      }
      expect(done, isTrue);
    } finally {
      debugPrint = print;
    }

    // It went everywhere, else this test would prove nothing.
    for (final page in ['list', 'album', 'stage', 'guessing', 'colouring']) {
      expect(said, contains(startsWith('SPEED 1 $page:')));
    }
    expect(said, contains('SPEED done'));
    // The app did save things, only not on the phone.
    final walked = await SharedPreferences.getInstance();
    expect(walked.getInt('stats_app_opens'), 1);
    expect(records.changes, isEmpty);
    expect(
        await records.getAllWithParameters(
            GetAllParameters(filter: PreferencesFilter(prefix: ''))),
        child);
    expect(asked, isEmpty, reason: 'the reminders of the phone');
    expect(painting.readAsBytesSync(), [1, 2, 3]);
    expect(folder.listSync(recursive: true).whereType<File>(), hasLength(1));

    await tester.pumpWidget(const SizedBox());
    messenger.setMockMethodCallHandler(paths, null);
    messenger.setMockMethodCallHandler(reminders, null);
    folder.deleteSync(recursive: true);
  });
}
