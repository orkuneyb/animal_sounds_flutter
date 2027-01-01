import 'package:animal_sounds_flutter/utils/shared_preferences/sp_constants.dart';
import 'package:animal_sounds_flutter/services/name_reader.dart';
import 'package:animal_sounds_flutter/services/voices.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fakes.dart';
import 'quiz_harness.dart' show finishSpeech;

/// The voice of the device: it may be there, be slow, or not exist at all.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAudio audio;
  setUp(() {
    audio = FakeAudio.install();
    // As long as Google Play has brought no recordings, the device reads.
    Voices.setForTest({});
  });

  const long = Duration(seconds: 12);

  testWidgets('the device reads as loud as the animals are', (tester) async {
    SharedPreferences.setMockInitialValues({SPConstants.animalSoundLevel: .2});
    NameReader().read('Hund', 'de');
    await tester.pump();
    await tester.pump();
    expect(audio.spoken, ['Hund']);
    expect(audio.speechVolume, .2);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a text ends when it was read', (tester) async {
    var over = false;
    NameReader().read('Welches Tier ist das?', 'de', limit: long)
        .then((_) => over = true);
    await tester.pump(const Duration(seconds: 8));
    expect(audio.spoken, ['Welches Tier ist das?']);
    expect(over, isFalse, reason: 'it is still being read');
    await finishSpeech();
    await tester.pump();
    expect(over, isTrue);
  });

  testWidgets('without a voice nobody waits for the limit', (tester) async {
    audio.voice = false;
    var over = false;
    NameReader().read('Welches Tier ist das?', 'de', limit: long)
        .then((_) => over = true);
    await tester.pump(NameReader.patience - const Duration(milliseconds: 100));
    expect(over, isFalse, reason: 'a slow one may still begin');
    await tester.pump(const Duration(milliseconds: 200));
    expect(over, isTrue);
  });

  testWidgets('a voice that does not tell its end is not waited for forever',
      (tester) async {
    var over = false;
    NameReader().read('Hund', 'de').then((_) => over = true);
    await tester.pump(NameReader.limit - const Duration(milliseconds: 100));
    expect(over, isFalse);
    await tester.pump(const Duration(milliseconds: 200));
    expect(over, isTrue);
  });

  testWidgets('a language the device cannot speak is not read in another one',
      (tester) async {
    audio.deviceLanguages = {'de'};
    var over = false;
    NameReader()
        .read('कुत्ता', 'hi', limit: long)
        .then((_) => over = true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(over, isTrue, reason: 'nobody waits for a voice that is not there');
    expect(audio.spoken, isEmpty);
    NameReader().read('Hund?', 'de');
    await tester.pump(const Duration(milliseconds: 100));
    expect(audio.spoken, ['Hund?']);
    await tester.pump(NameReader.limit);
  });

  testWidgets('a call ends the voice of the device, too', (tester) async {
    var over = false;
    NameReader()
        .read('Welches Tier ist das?', 'de', limit: long)
        .then((_) => over = true);
    await tester.pump(const Duration(seconds: 1));
    final stops = audio.speechStops;
    audio.takeSoundAway();
    await tester.pump();
    expect(over, isTrue);
    expect(audio.speechStops, stops + 1);
    await tester.pump(const Duration(minutes: 5));
    expect(audio.spoken, ['Welches Tier ist das?']);
  });

  testWidgets('the device says nothing while the phone rings', (tester) async {
    audio.ringing = true;
    var over = false;
    NameReader()
        .read('Welches Tier ist das?', 'de', limit: long)
        .then((_) => over = true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(over, isTrue);
    expect(audio.spoken, isEmpty);
  });

  group('with a recording', () {
    setUp(() {
      audio = FakeAudio.install();
      SharedPreferences.setMockInitialValues({SPConstants.animalSoundLevel: .4});
    });

    testWidgets('it is over when the recording is, as loud as in Settings',
        (tester) async {
      var over = false;
      NameReader().read('Köpek', 'tr').then((_) => over = true);
      await tester.pump();
      expect(audio.spoken, ['Köpek']);
      expect(audio.voiceVolume, .4);
      expect(over, isFalse);
      audio.finishRecording();
      await tester.pump();
      expect(over, isTrue);
      expect(audio.byDevice, 0);
    });

    testWidgets('one the device cannot play is read by its own voice',
        (tester) async {
      audio.playsRecordings = false;
      NameReader().read('Köpek', 'tr');
      await tester.pump();
      expect(audio.byDevice, 1);
      expect(audio.spoken, ['Köpek']);
      await tester.pump(NameReader.limit);
    });

    testWidgets('a call ends it, and nothing takes it up again',
        (tester) async {
      var over = false;
      NameReader()
          .read('Köpek', 'tr', limit: long)
          .then((_) => over = true);
      await tester.pump();
      audio.takeSoundAway();
      await tester.pump();
      expect(over, isTrue);
      // Neither while it rings nor afterwards, and not by the device either.
      await tester.pump(const Duration(minutes: 5));
      expect(audio.voiceVolume, isNull);
      expect(audio.spoken, ['Köpek']);
      expect(audio.byDevice, 0);
    });

    testWidgets('left in the middle, nobody goes on reading', (tester) async {
      final reader = NameReader()..read('Köpek', 'tr');
      await tester.pump();
      reader.dispose();
      await tester.pump(NameReader.limit);
      expect(audio.voiceVolume, isNull);
      expect(audio.byDevice, 0);
    });

    testWidgets('left before the recording was found, it does not start',
        (tester) async {
      final reader = NameReader()..read('Köpek', 'tr');
      reader.dispose();
      await tester.pump(NameReader.limit);
      expect(audio.spoken, isEmpty);
    });

    testWidgets('the reader of the last page does not stop the next one',
        (tester) async {
      var over = false;
      final last = NameReader()..read('Köpek', 'tr').then((_) => over = true);
      await tester.pump();
      NameReader().read('Kedi', 'tr');
      await tester.pump();
      expect(over, isTrue, reason: 'only one is heard at a time');
      last.dispose();
      await tester.pump();
      expect(audio.voiceVolume, .4);
      expect(audio.spoken, ['Köpek', 'Kedi']);
      expect(audio.byDevice, 0);
      await tester.pump(NameReader.limit);
    });
  });
}
