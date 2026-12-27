import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/stage/stage_parts.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// The smallest letters a note on the stage may have.
const smallest = 14.0;

void main() {
  setUpAll(loadAppFonts);

  for (final locale in const [
    'tr-TR', 'en-US', 'de-DE', 'es-ES', 'pt-BR', 'ru-RU', 'ar-SA', 'hi-IN', //
  ]) {
    testWidgets('no note on the stage is too small to read, $locale',
        (tester) async {
      FakeAudio.install();
      // The smallest phone. The longest notes are the only ones in question.
      const width = 320.0, height = 568.0;
      await pumpPage(
          tester, StagePage(animal: AnimalRepository.animals.first),
          language: locale, width: width, height: height);
      final note = find.byType(StageNote);
      final room = tester.getSize(note);
      final tall = tester.widget<StageNote>(note).height;
      final texts = {
        for (final animal in AnimalRepository.animals)
          animal.name: animal.funFacts
              .map((fact) => fact.tr())
              .reduce((a, b) => b.length < a.length ? b : a),
      };
      final longest = texts.entries.toList()
        ..sort((a, b) => b.value.length - a.value.length);
      final small = <String>[];
      for (final MapEntry(key: name, value: text) in longest.take(25)) {
        await pumpPage(
          tester,
          Center(
            child: SizedBox.fromSize(
              size: room,
              child: StageNote(text, height: tall, onTap: () {}),
            ),
          ),
          language: locale,
          width: width,
          height: height,
        );
        final shown =
            find.descendant(of: note, matching: find.byType(Text)).first;
        final scale = tester
            .renderObject<RenderBox>(shown)
            .getTransformTo(null)
            .storage[5]
            .abs();
        final size = tester.widget<Text>(shown).style!.fontSize! * scale;
        if (size < smallest) small.add('$name ${size.toStringAsFixed(1)}');
      }
      expect(small, isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
  }
}
