import 'dart:io';
import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/repositories/quiz_repository.dart';
import 'package:animal_sounds_flutter/widgets/animal_picture.dart';
import 'package:flutter_test/flutter_test.dart';

/// The pictures the app ships. The drawings they are made of lie outside of
/// it, in art/animal_images; scripts/art/webp.py turns one into the other.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the app ships one WebP picture per animal and nothing else', () {
    final files = Directory('assets/animal_images')
        .listSync()
        .map((file) => file.uri.pathSegments.last)
        .toSet();

    expect(files, {
      for (final animal in AnimalRepository.animals) '${animal.name}.webp',
    });
  });

  test('every picture opens, has a clear edge and an animal in it', () async {
    for (final animal in AnimalRepository.animals) {
      final file = File(animal.imagePath);
      final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
      final image = (await codec.getNextFrame()).image;
      final width = image.width, height = image.height;

      expect((width, height),
          (AnimalPicture.fileWidth, AnimalPicture.fileWidth),
          reason: animal.name);

      final pixels = (await image.toByteData())!;
      int alpha(int x, int y) => pixels.getUint8((y * width + x) * 4 + 3);
      for (final (x, y) in [
        (0, 0),
        (width - 1, 0),
        (0, height - 1),
        (width - 1, height - 1),
      ]) {
        expect(alpha(x, y), 0, reason: '${animal.name}: corner $x,$y');
      }
      var solid = 0;
      for (var y = 0; y < height; y += 4) {
        for (var x = 0; x < width; x += 4) {
          if (alpha(x, y) > 200) solid++;
        }
      }
      expect(solid / (width * height / 16), greaterThan(.05),
          reason: '${animal.name} is almost empty');
      image.dispose();
    }
  });

  test('only one place in the code knows where a picture lies', () {
    final places = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            file.readAsStringSync().contains('assets/animal_images/'))
          file.path.replaceAll(r'\', '/'),
    ];

    expect(places, ['lib/models/animal.dart']);
  });

  test('every quiz question shows a picture the app has', () {
    final pictures = [
      for (final question in QuizRepository.allQuestions()) ?question.imagePath,
    ];

    expect(pictures, isNotEmpty);
    for (final picture in pictures) {
      expect(File(picture).existsSync(), isTrue, reason: picture);
    }
  });

  test('a picture is named by its animal', () {
    expect(Animal.pictureOf('red_panda'), 'assets/animal_images/red_panda.webp');
    expect(AnimalRepository.animals.first.imagePath,
        Animal.pictureOf(AnimalRepository.animals.first.name));
  });
}
