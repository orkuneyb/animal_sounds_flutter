import 'dart:convert';

import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/stage/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The order of the homes and where each animal is met.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the walk passes every home once', () {
    expect(walk, unorderedEquals(AnimalHome.values));
  });

  test('every animal is met once, in its own home and landscape', () {
    final met = <int>[];
    for (final home in walk) {
      for (final stop in stopsOf(home)) {
        for (final animal in stop.animals) {
          expect(animal.home, home, reason: animal.name);
          expect(Scene.of(animal), stop.scene, reason: animal.name);
          met.add(animal.index);
        }
      }
    }
    expect(met, unorderedEquals(AnimalRepository.animals.map((a) => a.index)));
  });

  test('no stop is crowded, empty or much fuller than the next', () {
    for (final home in walk) {
      final sizes = <Scene, List<int>>{};
      for (final stop in stopsOf(home)) {
        sizes.putIfAbsent(stop.scene, () => []).add(stop.animals.length);
      }
      for (final MapEntry(key: scene, value: counts) in sizes.entries) {
        counts.sort();
        expect(counts.first, greaterThan(0), reason: scene.name);
        expect(counts.last, lessThanOrEqualTo(6), reason: scene.name);
        expect(counts.last - counts.first, lessThan(2), reason: scene.name);
      }
    }
  });

  test('a home begins with the animals that stand for it on the map', () {
    for (final home in walk) {
      expect(stopsOf(home).first.animals.take(2).map((a) => a.name),
          Scene.of(stopsOf(home).first.animals.first).look.guests);
    }
  });

  test('the sea is met above the water first, then below', () {
    final scenes = [for (final stop in stopsOf(AnimalHome.sea)) stop.scene];
    expect(scenes.first, Scene.shore);
    expect(scenes.last, Scene.deep);
    expect(scenes.lastIndexOf(Scene.shore), scenes.indexOf(Scene.deep) - 1);
  });

  group('an animal is found', () {
    Future<DiscoveryProvider> saved(Map<String, Object?> record) async {
      SharedPreferences.setMockInitialValues({
        'animal_discoveries': jsonEncode({
          '3': {'animalId': 3, ...record},
        }),
      });
      final provider = DiscoveryProvider();
      await Future<void>.delayed(Duration.zero);
      return provider;
    }

    test('by its sound, by its page, or in an older version', () async {
      for (final record in [
        {'soundListened': true, 'infoVisited': false},
        {'soundListened': false, 'infoVisited': true},
        {
          'soundListened': false,
          'infoVisited': false,
          'discoveredAt': '2026-01-01T00:00:00.000',
        },
      ]) {
        final provider = await saved(record);
        expect(provider.isFound(3), isTrue, reason: '$record');
        expect(provider.isFound(4), isFalse);
        expect(provider.foundOf(AnimalRepository.animals), 1);
      }
    });

    test('and not before', () async {
      final provider =
          await saved({'soundListened': false, 'infoVisited': false});
      expect(provider.isFound(3), isFalse);
      expect(provider.foundOf(AnimalRepository.animals), 0);
      await provider.markSoundListened(3);
      expect(provider.isFound(3), isTrue);
    });
  });
}
