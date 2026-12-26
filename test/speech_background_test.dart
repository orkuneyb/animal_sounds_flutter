import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// Texts read aloud must end when the child leaves the app.
void main() {
  setUpAll(loadAppFonts);

  for (final (name, page) in [
    ('info', AnimalInfoPage(animal: AnimalRepository.animals.first)),
    ('quiz start', const QuizStartPage()),
  ]) {
    testWidgets('speech on the $name page stops in the background',
        (tester) async {
      final audio = FakeAudio.install();
      await pumpPage(tester, page, language: 'tr-TR', width: 411);
      await tester.tap(find.byIcon(Icons.volume_up_rounded).first);
      await tester.pump();
      await tester.pump();
      expect(audio.spoken, isNotEmpty);
      expect(audio.spokenIn.toSet(), {'tr'});
      final spoken = audio.spoken.length;

      final stops = audio.speechStops;
      changeAppState(tester, AppLifecycleState.paused);
      await tester.pump();
      expect(audio.speechStops, greaterThan(stops));
      changeAppState(tester, AppLifecycleState.resumed);
      await tester.pump();
      expect(find.byIcon(Icons.stop_circle_rounded), findsNothing);
      expect(audio.spoken, hasLength(spoken), reason: 'nothing starts again');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  }

  for (final (name, page) in [
    ('the start of a game', const QuizStartPage()),
    ('the quiz', const QuizPage()),
    ('guessing the sound', const SoundGuessGamePage()),
  ]) {
    testWidgets('$name begins to read only while the app is on the screen',
        (tester) async {
      final audio = FakeAudio.install();
      await pumpPage(tester, page, language: 'tr-TR', width: 411);
      audio.spoken.clear();
      changeAppState(tester, AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 10));
      expect(audio.spoken, isEmpty);
      expect(audio.playing, isEmpty);
      changeAppState(tester, AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
  }
}
