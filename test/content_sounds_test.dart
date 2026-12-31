import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/sound_traits.dart';
import 'package:flutter_test/flutter_test.dart';

/// The sound files, their credits and what the app says about them agree.
void main() {
  List<Map<String, dynamic>> rows(String path) => [
        for (final row in jsonDecode(File(path).readAsStringSync()) as List)
          row as Map<String, dynamic>,
      ];
  final generated = jsonDecode(
    File('animal-sound-research/generated/generated_sounds.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final names = {for (final animal in AnimalRepository.animals) animal.name};

  test('every animal has a sound', () {
    for (final animal in AnimalRepository.animals) {
      expect(File(animal.soundPath).existsSync(), isTrue, reason: animal.name);
    }
  });

  for (final path in ['assets/credits.json', 'docs/credits/credits.json']) {
    test('a generated sound is credited as one, and only that, in $path', () {
      final sounds = rows(path).where((row) => row['kind'] == 'sound').toList();
      final credited = [for (final row in sounds) row['animal'] as String];
      expect(credited.toSet(), hasLength(credited.length), reason: 'twice');
      expect(names, containsAll(credited));
      expect(
        {
          for (final row in sounds)
            if (row['license'] == 'AI-generated') row['animal'],
        },
        generated.keys.toSet(),
      );
    });
  }

  test('a sound put together from several is marked, its makers are names', () {
    for (final path in ['assets/credits.json', 'docs/credits/credits.json']) {
      final marked = {
        for (final row in rows(path))
          if (row['put_together'] == true) row['animal']: row['author'],
      };
      expect(
        marked.keys,
        unorderedEquals(['bearded_dragon', 'chameleon', 'iguana', 'ostrich']),
        reason: path,
      );
      // The page says it in the parent's language, not the credit in English.
      for (final row in rows(path)) {
        expect(row['author'], isNot(contains('ut together')), reason: path);
      }
    }
  });

  test('sounds of movement are named so in the app', () {
    for (final MapEntry(key: animal, value: sound) in generated.entries) {
      expect(movementSounds.contains(animal), sound['kind'] == 'movement',
          reason: animal);
    }
  });

  for (final language in ['tr-TR', 'de-DE', 'es-ES', 'pt-BR', 'ru-RU']) {
    test('decimals are written with a comma in $language', () {
      final texts = File('assets/translations/$language.json')
          .readAsStringSync();
      final wrong = RegExp(r'(?<![\d.,])(?:\d{1,3}\.\d{1,2}(?![\d.])|0\.\d+)');
      expect([for (final m in wrong.allMatches(texts)) m[0]], isEmpty);
    });
  }
}
