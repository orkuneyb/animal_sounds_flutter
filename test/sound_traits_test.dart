import 'dart:math';

import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/sound_library.dart';
import 'package:animal_sounds_flutter/services/sound_traits.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => SoundLibrary.setForTest(null));

  final names = {for (final animal in AnimalRepository.animals) animal.name};

  /// Plays [rounds] rounds and hands each one to [check].
  void play(int rounds, void Function(GameProvider game) check) {
    final game = GameProvider(random: Random(7));
    for (var round = 0; round < rounds; round++) {
      game.pickNextRound();
      check(game);
    }
    game.dispose();
  }

  test('every name in the sound traits is an animal in the app', () {
    expect(notGuessable.difference(names), isEmpty);
    expect(movementSounds.difference(names), isEmpty);
    for (final group in soundAlikeGroups) {
      expect(group.difference(names), isEmpty, reason: '$group');
      expect(group.length, greaterThan(1), reason: '$group');
    }
  });

  test('a sound that is no voice is never asked for', () {
    expect(movementSounds.difference(notGuessable), isEmpty);
  });

  test('an animal in two groups sounds like the members of both', () {
    for (final name in ['puma', 'snow_leopard']) {
      expect(soundAlike(name, 'lion'), isTrue);
      expect(soundAlike('cat', name), isTrue);
    }
    // The two groups do not melt into one.
    expect(soundAlike('lion', 'cat'), isFalse);
    expect(soundAlike('duck', 'cow'), isFalse);
  });

  test('a zebra barks like a small dog, so neither is offered for the other',
      () {
    expect(soundAlike('zebra', 'dog'), isTrue);
    expect(soundAlike('zebra', 'horse'), isTrue);
    expect(soundAlike('dog', 'horse'), isFalse);
  });

  test('the sounds chosen on 31 December 2026 know what they sound like', () {
    const pairs = {
      'chameleon': 'bee',
      'llama': 'cow',
      'gibbon': 'owl',
      'otter': 'cat',
      'porcupine': 'pig',
      'okapi': 'pig',
      'peacock': 'rooster',
      'walrus': 'lion',
      'raccoon': 'turkey',
      'partridge': 'turkey',
    };
    for (final MapEntry(key: a, value: b) in pairs.entries) {
      expect(soundAlike(a, b), isTrue, reason: '$a and $b');
    }
    expect(soundAlike('walrus', 'bear'), isTrue);
    // The wild boar no longer barks.
    expect(soundAlike('wild_boar', 'dog'), isFalse);
  });

  test('a fly being caught and leaves being eaten are no voices', () {
    expect(movementSounds, containsAll(['chameleon', 'iguana']));
  });

  test('the sounds chosen on 1 January 2027 know what they sound like', () {
    const alike = {
      'monkey': ['chimpanzee', 'mandrill', 'owl', 'crow'],
      'tiger': ['bear', 'crocodile', 'orangutan'],
      'polar_bear': ['giraffe', 'lion', 'tiger'],
      'cheetah': ['cat', 'lion', 'bear'],
      'squirrel': ['cricket', 'grasshopper', 'mouse'],
      'ostrich': ['emu', 'hippopotamus', 'owl'],
      'reindeer': ['deer', 'hippopotamus', 'pig'],
      'bustard': ['crow'],
      'eagle': ['otter', 'seagull'],
      'giraffe': ['pig'],
      'pelican': ['stork'],
      'tarsier': ['mouse'],
      'jaguar': ['lion', 'tiger', 'walrus', 'crocodile', 'bustard'],
    };
    for (final MapEntry(key: a, value: others) in alike.entries) {
      for (final b in others) {
        expect(soundAlike(a, b), isTrue, reason: '$a and $b');
      }
    }
  });

  test('a rabbit that nibbles has no voice, a badger that growls has one', () {
    expect(movementSounds,
        containsAll(['rabbit', 'bearded_dragon', 'praying_mantis']));
    expect(movementSounds, isNot(contains('badger')));
    // A child still cannot know a badger by its growl.
    expect(notGuessable, contains('badger'));
  });

  test('Guess the Sound never asks for a sound nobody can guess', () {
    final offered = <String>{};
    play(5000, (game) {
      expect(notGuessable, isNot(contains(game.correctAnimal!.name)));
      offered.addAll(game.currentOptions.map((animal) => animal.name));
    });
    expect(offered, containsAll(notGuessable),
        reason: 'they stay in the game as wrong pictures');
  });

  test('no wrong answer sounds like the right one', () {
    final asked = <String>{};
    play(5000, (game) {
      final right = game.correctAnimal!;
      asked.add(right.name);
      expect(game.currentOptions, hasLength(4));
      expect({for (final a in game.currentOptions) a.index}, hasLength(4));
      expect(game.currentOptions, contains(right));
      for (final option in game.currentOptions) {
        if (option.index == right.index) continue;
        expect(soundAlike(option.name, right.name), isFalse,
            reason: '${option.name} offered for ${right.name}');
      }
    });
    expect(asked, names.difference(notGuessable));
  });

  for (final sounds in const [
    {'lion'},
    {'lion', 'tiger', 'cheetah'},
    {'bee', 'wasp', 'shark'},
  ]) {
    test('the game works with only $sounds', () {
      SoundLibrary.setForTest(sounds);
      play(200, (game) {
        expect(sounds.difference(notGuessable),
            contains(game.correctAnimal!.name));
        expect(game.currentOptions, hasLength(4));
      });
    });
  }

  for (final sounds in const [
    <String>{},
    {'shark'},
  ]) {
    test('the game does not crash with only $sounds', () {
      SoundLibrary.setForTest(sounds);
      play(20, (game) => expect(game.currentOptions, hasLength(4)));
    });
  }
}
