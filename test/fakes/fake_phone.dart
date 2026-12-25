import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_local_notifications_platform_interface/flutter_local_notifications_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// The phone around the app: its reminders, its settings and the version it
/// has installed. Says yes to everything.
abstract final class FakePhone {
  /// What the phone was asked for since [install].
  static final List<MethodCall> asked = [];

  static Iterable<String> get calls => asked.map((call) => call.method);

  static void install() {
    asked.clear();
    // The test host is not Android, so the plugin does not pick its platform
    // implementation by itself.
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
    for (final name in const [
      'dexterous.com/flutter/local_notifications',
      'com.spencerccf.app_settings/methods',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (call) async {
        asked.add(call);
        return true;
      });
    }
    // ignore: invalid_use_of_visible_for_testing_member
    PackageInfo.setMockInitialValues(
        appName: 'Animal Sounds',
        packageName: 'com.devork.animalsounds',
        version: '2.0.0',
        buildNumber: '18',
        buildSignature: '');
  }

  /// Gives the app a microphone, if it is [allowed] to use it, and a folder
  /// for what it hears.
  static void microphone({required bool allowed}) {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const folders = MethodChannel('plugins.flutter.io/path_provider');
    messenger
      ..setMockMethodCallHandler(
          const MethodChannel('com.devork.animalsounds/recorder'),
          (_) async => allowed)
      ..setMockMethodCallHandler(folders, (_) async => 'C:/no-such-folder');
    addTearDown(() => messenger.setMockMethodCallHandler(folders, null));
  }
}
