import 'dart:io';

import 'package:animal_sounds_flutter/services/sound_cache.dart';
import 'package:animal_sounds_flutter/services/sound_player.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fakes.dart';

const asset = 'animal_sounds/lion.mp3';
const lion = 'assets/$asset';

/// audioplayers plays a sound from a file that it writes first. On a phone
/// without any room it cannot, and Android deletes the files of a running app
/// to make room. The sounds have to be heard all the same.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAudio audio;
  late Directory temp;
  late File file;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    audio = FakeAudio.install()..looksForFiles = true;
    temp = Directory.systemTemp.createTempSync('sound_room');
    file = File('${temp.path}/sounds/$asset');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => temp.path.replaceAll(r'\', '/'));
    SoundCache.install();
  });
  tearDown(() {
    AudioCache.instance = AudioCache();
    temp.deleteSync(recursive: true);
  });

  /// A file in the place of the folder: nothing can be written below it.
  void takeRoom() => File('${temp.path}/sounds').writeAsStringSync('full');
  void giveRoom() => File('${temp.path}/sounds').deleteSync();

  /// What Android does when room runs out.
  void emptyCache() =>
      Directory('${temp.path}/sounds').deleteSync(recursive: true);

  final inMemory = isA<BytesSource>().having((source) => source.bytes, 'bytes',
      File('assets/$asset').readAsBytesSync());

  group('A sound', () {
    test('lies in its file, and is not written a second time', () async {
      expect(await SoundCache.source(asset), isA<AssetSource>());
      expect(file.lengthSync(), File(lion).lengthSync());
      file.writeAsStringSync('still the first one');
      expect(await SoundCache.source(asset), isA<AssetSource>());
      expect(file.readAsStringSync(), 'still the first one');
    });

    test('is written again when its file is gone', () async {
      await SoundCache.source(asset);
      emptyCache();
      expect(await SoundCache.source(asset), isA<AssetSource>());
      expect(file.lengthSync(), File(lion).lengthSync());
    });

    test('comes from memory as long as there is no room', () async {
      takeRoom();
      expect(await SoundCache.source(asset), inMemory);
      giveRoom();
      expect(await SoundCache.source(asset), isA<AssetSource>());
    });

    test('comes from memory when its file is gone for want of room', () async {
      await SoundCache.source(asset);
      emptyCache();
      takeRoom();
      expect(await SoundCache.source(asset), inMemory);
      expect(await SoundCache.source(asset), inMemory);
    });
  });

  group('The player', () {
    /// Files are written in real time, which a test otherwise stops.
    Future<bool?> play(WidgetTester tester, SoundPlayer player) =>
        tester.runAsync(() => player
            .play(lion)
            // The plugin itself gives up only after 30 seconds.
            .timeout(const Duration(seconds: 5), onTimeout: () => false));

    testWidgets('goes on when Android deletes the files of the running app',
        (tester) async {
      final player = SoundPlayer();
      expect(await play(tester, player), isTrue);
      audio.finish();
      emptyCache();
      expect(await play(tester, player), isTrue);
      expect(audio.started, ['lion.mp3', 'lion.mp3']);
      expect(audio.fromMemory, isEmpty);
      audio.finish();
      emptyCache();
      takeRoom();
      expect(await play(tester, player), isTrue);
      expect(audio.fromMemory, ['lion.mp3']);
      player.dispose();
    });

    testWidgets('plays from memory without any room', (tester) async {
      takeRoom();
      final player = SoundPlayer();
      expect(await play(tester, player), isTrue);
      expect(audio.playing, ['lion.mp3']);
      expect(audio.fromMemory, ['lion.mp3']);
      player.dispose();
    });
  });
}
