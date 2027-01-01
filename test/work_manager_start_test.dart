import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Google's ads bring WorkManager along, and it opens a database at every start
/// of the app. On a phone without any room that failed on a thread of its own
/// and ended the app, so the app starts WorkManager itself.
///
/// The fault is only seen on a phone; here the parts are kept together.
void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final buildGradle = File('android/app/build.gradle').readAsStringSync();
  final start = File(
    'android/app/src/main/kotlin/com/devork/animalsounds/WorkManagerStart.kt',
  );

  test('WorkManager does not start by itself', () {
    // With both of them WorkManager would be started twice, and it ends the
    // app for that.
    expect(
      manifest,
      matches(RegExp(
        r'<meta-data\s+android:name="androidx\.work\.WorkManagerInitializer"\s+'
        r'tools:node="remove"\s*/>',
      )),
    );
  });

  test('the app starts it in the same place', () {
    final provider = RegExp(
      r'<provider\s[^>]*androidx\.startup\.InitializationProvider[\s\S]*?</provider>',
    ).firstMatch(manifest)?.group(0);

    expect(provider, isNotNull);
    expect(provider, contains(r'"${applicationId}.androidx-startup"'));
    // The other libraries keep their own entries.
    expect(provider, contains('tools:node="merge"'));
    expect(
      provider,
      matches(RegExp(
        r'android:name="com\.devork\.animalsounds\.WorkManagerStart"\s+'
        r'android:value="androidx\.startup"',
      )),
    );
  });

  test('only a database without room is left out', () {
    expect(start.existsSync(), isTrue);
    final source = start.readAsStringSync();
    expect(source, contains('Initializer<WorkManager>'));
    expect(source, contains('WorkManager.initialize('));
    expect(source, contains('.setTaskExecutor('));
    expect(source, contains('e !is SQLiteException'));
    expect(source, contains('throw e'));
  });

  test('the libraries are the ones the ads bring', () {
    // To be looked up again with every new version of google_mobile_ads, in
    // META-INF/androidx.work_work-runtime.version of the package.
    expect(buildGradle, contains("'androidx.work:work-runtime:2.7.0'"));
    expect(buildGradle, contains("'androidx.startup:startup-runtime:1.1.1'"));
  });
}
