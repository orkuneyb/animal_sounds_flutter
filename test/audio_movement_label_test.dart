import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/pages/animal_sound_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/sound_library.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// The note that a sound is movement and not a voice, with the real texts.
void main() {
  setUpAll(loadAppFonts);
  tearDown(() => SoundLibrary.setForTest(null));

  final butterfly =
      AnimalRepository.animals.firstWhere((a) => a.name == 'butterfly');

  for (final language in languages) {
    testWidgets('fits a small phone in $language', (tester) async {
      FakeAudio.install();
      SoundLibrary.setForTest({'butterfly'});
      final texts = jsonDecode(
        File('assets/translations/$language.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(texts, contains('movement_sound'));

      await pumpPage(
        tester,
        AnimalSoundPage(animal: butterfly),
        language: language,
        width: 320,
        textScale: 1.3,
      );
      expect(find.text(texts['movement_sound'] as String), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
