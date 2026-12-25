import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/home/home_model.dart';
import 'package:animal_sounds_flutter/home/home_painters.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/stage/scene.dart';
import 'package:animal_sounds_flutter/stage/stage_picture.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pictures that are handed in instead of loaded.
class _Pictures extends HeldPictures {
  final Map<String, ui.Image> images = {};

  @override
  ui.Image? operator [](String asset) => images[asset];
}

const _red = Color(0xFFFF0000);

Future<ui.Image> _file(String asset, {Color? silhouette}) async {
  final bytes = await rootBundle.load(asset);
  final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List(),
      targetWidth: 128);
  final image = (await codec.getNextFrame()).image;
  if (silhouette == null) return image;
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawImage(
      image,
      Offset.zero,
      Paint()..colorFilter = ColorFilter.mode(silhouette, BlendMode.srcIn));
  return recorder.endRecording().toImage(image.width, image.height);
}

Future<ByteData> _draw(CustomPainter painter, Size size) async {
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), size);
  final image = await recorder
      .endRecording()
      .toImage(size.width.round(), size.height.round());
  return (await image.toByteData())!;
}

/// How much of [size] shows the red of an animal, and its lowest row.
(int, int) _seen(ByteData pixels, Size size) {
  var count = 0, lowest = 0;
  for (var i = 0; i < pixels.lengthInBytes; i += 4) {
    if (pixels.getUint8(i) > 200 &&
        pixels.getUint8(i + 1) < 40 &&
        pixels.getUint8(i + 2) < 40) {
      count++;
      lowest = i ~/ 4 ~/ size.width;
    }
  }
  return (count, lowest);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const size = Size(172, 118);

  test('every animal hides, but can be seen, and comes out whole', () async {
    final hides = {
      for (final scene in Scene.values) scene.hides: await _file(scene.hides),
    };
    for (final Animal animal in AnimalRepository.animals) {
      final pictures = _Pictures()
        ..images.addAll(hides)
        ..images[animal.imagePath] =
            await _file(animal.imagePath, silhouette: _red);
      Future<(int, int)> seen({required bool found}) async => _seen(
          await _draw(
            ResidentPainter(
              animal: animal,
              model: HomeModel()..show(animal.index, found: found),
              pictures: pictures,
              near: 1,
            ),
            size,
          ),
          size);

      final (whole, foot) = await seen(found: true);
      final (part, _) = await seen(found: false);
      expect(foot, greaterThan(size.height * .65), reason: animal.name);
      expect(part / whole, inInclusiveRange(.10, .85),
          reason: '${animal.name}: $part of $whole');
    }
  });

  test('a jump ends where the animal stands from then on', () async {
    final animal = AnimalRepository.animals.first;
    final pictures = _Pictures()
      ..images[Scene.of(animal).hides] = await _file(Scene.of(animal).hides)
      ..images[animal.imagePath] =
          await _file(animal.imagePath, silhouette: _red);
    final model = HomeModel()
      ..show(animal.index, found: false)
      ..show(animal.index, found: true);
    final painter = ResidentPainter(
        animal: animal, model: model, pictures: pictures, near: 1);
    while (model.out(animal.index) < .96) {
      model.tick(.01);
    }
    expect(model.out(animal.index), lessThan(1));
    final (last, lastFoot) = _seen(await _draw(painter, size), size);
    while (model.out(animal.index) < 1) {
      model.tick(.01);
    }
    final (then, thenFoot) = _seen(await _draw(painter, size), size);
    expect(last / then, closeTo(1, .06));
    expect((lastFoot - thenFoot).abs(), lessThan(5));
  });

  group('the landscape', () {
    late _Pictures pictures;
    const screen = Size(360, 640);

    /// Red grows to the right; blue tells one landscape from the other.
    Future<ui.Image> slope(int blue) async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      for (var x = 0; x < 256; x++) {
        canvas.drawRect(Rect.fromLTWH(x * 1.0, 0, 1, 144),
            Paint()..color = Color.fromARGB(255, x, 0, blue));
      }
      return recorder.endRecording().toImage(256, 144);
    }

    setUp(() async {
      pictures = _Pictures()
        ..images[Scene.shore.picture] = await slope(0)
        ..images[Scene.deep.picture] = await slope(255);
    });

    Future<Color> at(
      WidgetTester tester,
      double page,
      List<Scene> scenes, {
      bool mirrored = false,
      double x = 180,
    }) async {
      final pages = PageController();
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox.fromSize(
            size: screen,
            child: PageView(controller: pages, children: [
              for (final _ in scenes) const SizedBox(),
            ]),
          ),
        ),
      ));
      pages.jumpTo(page * screen.width);
      final pixels = (await tester.runAsync(() => _draw(
          LandscapePainter(
              scenes: scenes,
              pages: pages,
              pictures: pictures,
              mirrored: mirrored),
          screen)))!;
      final i = (320 * 360 + x.round()) * 4;
      return Color.fromARGB(pixels.getUint8(i + 3), pixels.getUint8(i),
          pixels.getUint8(i + 1), pixels.getUint8(i + 2));
    }

    int red(Color color) => (color.r * 255).round();
    int blue(Color color) => (color.b * 255).round();

    testWidgets('stands still under the animals', (tester) async {
      const walk = [Scene.shore, Scene.shore, Scene.shore];
      // A finger pulls by a quarter: what was in the middle is now further
      // to the left by a quarter of the screen.
      final before = await at(tester, 0, walk);
      final after = await at(tester, .25, walk, x: 90);
      expect(red(after), closeTo(red(before), 2));
      expect(red(await at(tester, 1, walk)), greaterThan(red(before) + 40));
    });

    testWidgets('goes the other way where people read to the left',
        (tester) async {
      const walk = [Scene.shore, Scene.shore, Scene.shore];
      final first = await at(tester, 0, walk, mirrored: true);
      expect(red(await at(tester, 1, walk, mirrored: true)),
          lessThan(red(first) - 40));
    });

    testWidgets('never shows its end', (tester) async {
      final walk = List.filled(8, Scene.shore);
      for (final mirrored in [false, true]) {
        for (final (page, x) in [(0.0, 0.0), (7.0, 359.0)]) {
          final color =
              await at(tester, page, walk, mirrored: mirrored, x: x);
          expect(color.a, 1);
        }
      }
    });

    testWidgets('dives from the shore into the deep', (tester) async {
      const walk = [Scene.shore, Scene.deep];
      expect(blue(await at(tester, 0, walk)), 0);
      expect(blue(await at(tester, .5, walk)), closeTo(128, 3));
      expect(blue(await at(tester, 1, walk)), 255);
      // Each of them shows its middle: only one stop belongs to it.
      expect(red(await at(tester, 0, walk)), closeTo(128, 2));
      expect(red(await at(tester, 1, walk)), closeTo(128, 2));
    });

    testWidgets('shows its colours until the drawing is there',
        (tester) async {
      pictures.images.clear();
      expect((await at(tester, 0, [Scene.shore])).a, 1);
    });
  });
}
