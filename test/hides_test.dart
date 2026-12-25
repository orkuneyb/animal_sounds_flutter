import 'dart:io';
import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/stage/scene.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The drawings an animal hides behind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every landscape has a hiding place that covers what is behind it',
      () async {
    for (final asset in {for (final scene in Scene.values) scene.hides}) {
      final bytes = await rootBundle.load(asset);
      final codec =
          await ui.instantiateImageCodec(bytes.buffer.asUint8List());
      final image = (await codec.getNextFrame()).image;
      final pixels = (await image.toByteData())!;
      int alpha(double x, double y) => pixels.getUint8(
          ((y * (image.height - 1)).round() * image.width +
                      (x * (image.width - 1)).round()) *
                  4 +
              3);

      expect(image.width, 560, reason: asset);
      expect(image.width / image.height, inInclusiveRange(1.5, 4),
          reason: asset);
      // Cut out: nothing is left of the paper it was drawn on.
      expect(alpha(0, 0), 0, reason: asset);
      expect(alpha(1, 0), 0, reason: asset);
      // Dense at its foot, where the body of the animal is.
      for (var x = .15; x < .86; x += .01) {
        expect(alpha(x, .85), greaterThan(150), reason: '$asset at $x');
      }
    }
  });

  test('every hiding place that is shipped is used', () {
    final files = [
      for (final file in Directory('assets/props').listSync())
        file.path.replaceAll(r'\', '/'),
    ];
    expect(files, unorderedEquals({for (final s in Scene.values) s.hides}));
  });
}
