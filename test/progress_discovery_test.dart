import 'dart:convert';

import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/sound_library.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The provider loads from SharedPreferences in its constructor.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

// Animal indexes used below.
const lion = 0;
final silent = AnimalRepository.animals
    .firstWhere((animal) => animal.name == 'shark')
    .index;

Future<DiscoveryProvider> open() async {
  final provider = DiscoveryProvider();
  await settle();
  return provider;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SoundLibrary.setForTest({
      for (final animal in AnimalRepository.animals)
        if (animal.index != silent) animal.name,
    });
  });
  tearDown(() => SoundLibrary.setForTest(null));

  test('an animal without a sound is discovered by its info page', () async {
    final discovery = await open();
    final found = <int>[];
    discovery.onAnimalDiscovered = found.add;

    await discovery.markInfoVisited(silent);
    await discovery.markInfoVisited(silent);

    expect(discovery.isDiscovered(silent), isTrue);
    expect(discovery.getDiscovery(silent).discoveredAt, isNotNull);
    expect(found, [silent]);
  });

  test('an animal with a sound still needs both steps', () async {
    final discovery = await open();
    final found = <int>[];
    discovery.onAnimalDiscovered = found.add;

    await discovery.markInfoVisited(lion);
    expect(discovery.isDiscovered(lion), isFalse);
    await discovery.markSoundListened(lion);
    expect(discovery.isDiscovered(lion), isTrue);
    expect(found, [lion]);
  });

  test('the collection can be completed', () async {
    final discovery = await open();
    for (final animal in AnimalRepository.animals) {
      await discovery.markInfoVisited(animal.index);
      if (animal.hasSound) await discovery.markSoundListened(animal.index);
    }
    expect(discovery.progressPercentage, 1.0);
  });

  test('saved progress counts, and stays when a sound is added later',
      () async {
    // Saved by an older version: info read, nothing to listen to.
    SharedPreferences.setMockInitialValues({
      'animal_discoveries': jsonEncode({
        '$silent': {
          'animalId': silent,
          'soundListened': false,
          'infoVisited': true,
          'discoveredAt': null,
        },
        '$lion': {
          'animalId': lion,
          'soundListened': false,
          'infoVisited': true,
          'discoveredAt': null,
        },
      }),
    });
    final before = await open();
    expect(before.isDiscovered(silent), isTrue);
    expect(before.isDiscovered(lion), isFalse);

    SoundLibrary.setForTest(null); // the update brings the missing sound
    final after = await open();
    expect(after.isDiscovered(silent), isTrue);
    expect(after.isDiscovered(lion), isFalse);
  });
}
