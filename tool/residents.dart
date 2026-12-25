import 'dart:io';
import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/home/home_model.dart';
import 'package:animal_sounds_flutter/home/home_painters.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/stage/scene.dart';
import 'package:animal_sounds_flutter/stage/stage_picture.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// All 153 animals behind their hiding places, halfway out and in the open,
/// on three sheets in build/screens:
///
///     flutter test tool/residents.dart
void main() {
  const cell = Size(172, 118), columns = 13, pixels = 1.0;

  testWidgets('sheets', (tester) async {
    final animals = [for (final home in walk) ...animalsOf(home)];
    final pictures = HeldPictures()
      ..hold({
        for (final animal in AnimalRepository.animals) ...[
          animal.imagePath,
          Scene.of(animal).hides,
        ],
      }, ImageConfiguration.empty);
    await tester.runAsync(() async {
      while (pictures.held.any((asset) => pictures[asset] == null)) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });

    for (final (name, out) in [('hidden', 0.0), ('half', .5), ('found', 1.0)]) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(pixels);
      for (final (i, animal) in animals.indexed) {
        canvas
          ..save()
          ..translate(
              i % columns * cell.width, i ~/ columns * (cell.height + 10) + 10)
          ..drawRect(Offset.zero & cell,
              Paint()..color = Scene.of(animal).look.ground);
        final model = HomeModel()..show(animal.index, found: out == 1);
        if (out == .5) model.show(animal.index, found: true);
        while (model.out(animal.index) < out) {
          model.tick(.02);
        }
        ResidentPainter(
                animal: animal, model: model, pictures: pictures, near: 1)
            .paint(canvas, cell);
        canvas.restore();
      }
      final rows = (animals.length / columns).ceil();
      await tester.runAsync(() async {
        final image = await recorder.endRecording().toImage(
            (columns * cell.width * pixels).round(),
            (rows * (cell.height + 10) * pixels).round() + 10);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/screens/residents-$name.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }
  });
}
