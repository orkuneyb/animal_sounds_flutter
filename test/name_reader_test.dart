import 'package:animal_sounds_flutter/services/name_reader.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'quiz_harness.dart' show finishSpeech;

/// The voice of the device: it may be there, be slow, or not exist at all.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAudio audio;
  setUp(() => audio = FakeAudio.install());

  const long = Duration(seconds: 12);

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
}
