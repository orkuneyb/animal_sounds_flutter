import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:flutter_test/flutter_test.dart';

const languages = [
  'en-US', 'tr-TR', 'ru-RU', 'pt-BR', 'hi-IN', 'es-ES', 'ar-SA', 'de-DE', //
];

String rawTexts(String language) =>
    File('assets/translations/$language.json').readAsStringSync();

/// Keys of [texts], nested ones as "block.key".
Set<String> keysOf(Map<String, dynamic> texts, [String prefix = '']) => {
      for (final MapEntry(:key, :value) in texts.entries)
        if (value is Map<String, dynamic>)
          ...keysOf(value, '$prefix$key.')
        else
          '$prefix$key',
    };

void main() {
  final english = jsonDecode(rawTexts('en-US')) as Map<String, dynamic>;

  for (final language in languages) {
    group(language, () {
      final raw = rawTexts(language);
      final texts = jsonDecode(raw) as Map<String, dynamic>;

      test('has the same keys as en-US, nested ones included', () {
        expect(keysOf(texts), keysOf(english));
      });

      // jsonDecode silently keeps the last of two equal keys, so the file has
      // to be counted.
      test('defines no key twice', () {
        final written = RegExp(r'^\s*"[^"]+":\s*"', multiLine: true);
        expect(written.allMatches(raw), hasLength(keysOf(texts).length));
      });

      test('uses one name per animal', () {
        final names = texts['animal_names'] as Map<String, dynamic>;
        for (final animal in AnimalRepository.animals) {
          expect(names[animal.name], texts[animal.name], reason: animal.name);
        }
      });
    });
  }

  test('picture facts agree with the texts of the animal', () {
    final animals = {for (final a in AnimalRepository.animals) a.name: a};
    // "I am omnivorous", "Omnivorous. Rodents, birds, fruits and insects".
    expect(animals['dog']!.food, AnimalFood.everything);
    expect(animals['fox']!.food, AnimalFood.everything);
    // Clams and sea snails, like the starfish.
    expect(animals['walrus']!.food, AnimalFood.meat);
    // 80-150 cm, like the crane and the stork.
    expect(animals['flamingo']!.bigness, AnimalSize.same);
  });
}
