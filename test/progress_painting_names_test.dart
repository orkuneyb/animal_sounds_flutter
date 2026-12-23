import 'dart:io';

import 'package:animal_sounds_flutter/providers/coloring_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('paintings_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => folder.path,
    );
  });
  tearDown(() => folder.deleteSync(recursive: true));

  test('a painting keeps its animal after a restart', () async {
    await ColoringProvider().savePainting(Uint8List(1), 'sea_turtle');

    final reopened = ColoringProvider();
    await reopened.loadSavedPaintings();
    expect(reopened.savedPaintings.single.animalName, 'sea_turtle');
  });

  test('a file saved the old way is recognised', () async {
    File('${folder.path}/paintings/painting_seaturtle_1763200000000.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync([0]);

    final provider = ColoringProvider();
    await provider.loadSavedPaintings();
    final painting = provider.savedPaintings.single;
    expect(painting.animalName, 'sea_turtle');
    expect(painting.createdAt.millisecondsSinceEpoch, 1763200000000);
  });

  test('every animal is found by its old and its new file name', () {
    for (final animal in AnimalRepository.animals) {
      expect(ColoringProvider.animalNameFrom(animal.name), animal.name);
      expect(
        ColoringProvider.animalNameFrom(animal.name.replaceAll('_', '')),
        animal.name,
      );
    }
    expect(ColoringProvider.animalNameFrom('unicorn'), 'unicorn');
  });
}
