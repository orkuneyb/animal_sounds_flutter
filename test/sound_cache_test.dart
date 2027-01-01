import 'dart:io';

import 'package:animal_sounds_flutter/services/sound_cache.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sounds are unpacked into one folder, and what earlier starts left is gone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('sound_cache');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => temp.path);
  });
  tearDown(() {
    AudioCache.instance = AudioCache();
    temp.deleteSync(recursive: true);
  });

  void file(String path) => File('${temp.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync('x');

  test('every start uses the same folder', () {
    SoundCache.install();
    final first = AudioCache.instance.cacheId;
    SoundCache.install();
    expect(AudioCache.instance.cacheId, first);
  });

  test('only the folders of earlier starts are deleted', () async {
    const old = '0b7ce0c4-9a0b-4a53-8a8e-3f5d3b6a1c11';
    const other = '3f0a2d7e-1111-4222-8333-444455556666';
    file('$old/animal_sounds/lion.mp3');
    file('$other/something.txt');
    file('sounds/animal_sounds/cat.mp3');
    file('voice_recording_1.m4a');
    file('somebody/animal_sounds/dog.mp3');
    await SoundCache.sweep();
    expect(
      [
        for (final entry in temp.listSync())
          entry.uri.pathSegments.lastWhere((part) => part.isNotEmpty),
      ]..sort(),
      [other, 'somebody', 'sounds', 'voice_recording_1.m4a']..sort(),
    );
  });

  test('without a folder nothing is thrown', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => '${temp.path}/gone');
    await SoundCache.sweep();
  });
}
