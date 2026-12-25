import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/home/home_model.dart';
import 'package:animal_sounds_flutter/home/home_painters.dart';
import 'package:animal_sounds_flutter/nature/soft_spot.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/stage/animal_painter.dart';
import 'package:animal_sounds_flutter/stage/scene.dart';
import 'package:animal_sounds_flutter/stage/scene_painters.dart';
import 'package:animal_sounds_flutter/stage/stage_facts.dart';
import 'package:animal_sounds_flutter/stage/stage_model.dart';
import 'package:animal_sounds_flutter/stage/stage_picture.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Takes down every paint that is used on it.
class _Paints extends Fake implements Canvas {
  final List<Paint> paints = [];

  /// Those that work out their colours while they are drawn.
  Iterable<Paint> get gradients =>
      paints.where((paint) => paint.shader is ui.Gradient);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    paints.addAll(invocation.positionalArguments.whereType<Paint>());
  }
}

/// Every picture is a grey square.
class _Pictures extends HeldPictures {
  _Pictures(this.picture);

  final ui.Image picture;

  @override
  ui.Image? operator [](String asset) => picture;
}

class _Picture extends StagePicture {
  _Picture(this.image);

  @override
  final ui.Image image;
}

/// Shadows and dust: soft spots that are drawn once and then only copied.
/// A gradient that moves over the edge of the screen brought the renderer of
/// the emulator without a graphics card down, every time.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ui.Image> draw(void Function(Canvas) paint, int width, int height) {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder));
    return recorder.endRecording().toImage(width, height);
  }

  Future<List<int>> alphas(ui.Image image, int row) async {
    final bytes = (await image.toByteData())!;
    return [
      for (var x = 0; x < image.width; x++)
        bytes.getUint8((row * image.width + x) * 4 + 3),
    ];
  }

  test('a shadow is dense in the middle and gone at its edge', () async {
    final image = await draw(
        (canvas) => SoftSpot.shadow(
            canvas, const Rect.fromLTWH(10, 10, 100, 20)),
        120,
        40);
    final middle = await alphas(image, 20);
    expect(middle[60], closeTo(107, 6));
    expect(middle[35], closeTo(77, 8));
    expect(middle[12], lessThan(12));
    expect(middle[5], 0);
    expect(middle[40], closeTo(middle[79], 4));
    expect((await alphas(image, 11))[60], closeTo(23, 6));
    expect((await alphas(image, 5)).every((alpha) => alpha == 0), isTrue);
  });

  test('a shadow is paler when the animal is in the air', () async {
    final image = await draw(
        (canvas) => SoftSpot.shadow(
            canvas, const Rect.fromLTWH(0, 0, 100, 20),
            strength: .5),
        100,
        20);
    expect((await alphas(image, 10))[50], closeTo(54, 5));
  });

  test('dust has the colour of its ground', () async {
    final image = await draw(
        (canvas) => SoftSpot.dust(
            canvas, const Offset(20, 20), 20, const Color(0xFFFF8000)),
        40,
        40);
    final bytes = (await image.toByteData())!;
    final middle = (20 * 40 + 20) * 4;
    expect(bytes.getUint8(middle), 255);
    expect(bytes.getUint8(middle + 1), closeTo(128, 3));
    expect(bytes.getUint8(middle + 2), 0);
    expect(bytes.getUint8(middle + 3), 255);
    expect((await alphas(image, 20))[1], closeTo(26, 8));
  });

  test('no gradient passes by in a home, whatever an animal does', () async {
    final pictures = _Pictures(await draw(
        (canvas) => canvas.drawPaint(Paint()..color = Colors.grey), 8, 8));
    for (final animal in AnimalRepository.animals) {
      final model = HomeModel()..show(animal.index, found: false);
      final painter = ResidentPainter(
          animal: animal, model: model, pictures: pictures, near: 1);
      final canvas = _Paints();
      painter.paint(canvas, const Size(170, 120));
      model.show(animal.index, found: true);
      while (model.out(animal.index) < 1) {
        model.tick(.05);
        painter.paint(canvas, const Size(170, 120));
      }
      painter.paint(canvas, const Size(170, 120));
      expect(canvas.paints, isNotEmpty);
      expect(canvas.gradients, isEmpty, reason: animal.name);
    }
  });

  test('no gradient moves on the stage', () async {
    const place = Rect.fromLTWH(40, 200, 280, 260), screen = Size(360, 640);
    final picture = _Picture(await draw(
        (canvas) => canvas.drawPaint(Paint()..color = Colors.grey), 8, 8));
    for (final animal in AnimalRepository.animals) {
      final model = StageModel()
        ..hop()
        ..tick(.05)
        ..tick(.1);
      expect(model.bits, isNotEmpty);
      final canvas = _Paints();
      AnimalPainter(
        model: model,
        picture: picture,
        box: boxOf(animal),
        move: moveOf(animal),
        scene: Scene.of(animal),
        place: place,
      ).paint(canvas, screen);
      ForegroundPainter(
        model: model,
        scene: Scene.of(animal),
        animal: place,
        size: screen,
      ).paint(canvas, screen);
      expect(canvas.paints, isNotEmpty);
      expect(canvas.gradients, isEmpty, reason: animal.name);
    }
  });
}
