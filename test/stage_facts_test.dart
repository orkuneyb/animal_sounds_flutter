import 'dart:io';
import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/stage/stage_facts.dart';
import 'package:flutter_test/flutter_test.dart';

/// The numbers the stage moves the animals by come from
/// scripts/art/stage_facts.py. They have to fit the pictures and the sounds
/// that are in the app now.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final animals = AnimalRepository.animals;
  Animal animal(String name) => animals.singleWhere((a) => a.name == name);

  test('every animal has a box and a call, and nobody else has', () {
    final names = {for (final a in animals) a.name};
    expect(stageBoxes.keys.toSet(), names);
    expect(stageCalls.keys.toSet(), names);
  });

  test('the box is where the animal is in its picture', () async {
    for (final a in animals) {
      final codec =
          await ui.instantiateImageCodec(File(a.imagePath).readAsBytesSync());
      final image = (await codec.getNextFrame()).image;
      final pixels = (await image.toByteData())!;
      final width = image.width, height = image.height;
      var left = width, top = height, right = 0, bottom = 0;
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          if (pixels.getUint8((y * width + x) * 4 + 3) <= 40) continue;
          if (x < left) left = x;
          if (x >= right) right = x + 1;
          if (y < top) top = y;
          if (y >= bottom) bottom = y + 1;
        }
      }
      image.dispose();
      final box = boxOf(a);
      for (final (made, seen) in [
        (box.left, left / width),
        (box.top, top / height),
        (box.right, right / width),
        (box.bottom, bottom / height),
      ]) {
        expect(made, closeTo(seen, .01), reason: a.name);
      }
    }
  });

  test('the calls were read from the sounds that are shipped', () {
    // Replaced a sound? Run: python scripts/art/stage_facts.py
    final heard = {
      for (final match in RegExp(r"'(\w+)':\s*'\w+', // (\d+) bytes").allMatches(
          File('lib/stage/stage_facts.g.dart').readAsStringSync()))
        match[1]!: int.parse(match[2]!),
    };
    expect(heard, hasLength(animals.length));
    for (final a in animals) {
      expect(File(a.soundPath).lengthSync(), heard[a.name], reason: a.name);
    }
  });

  test('a call goes from silent to its loudest', () {
    for (final a in animals) {
      final call = levelsOf(a);
      expect(call.seconds, inInclusiveRange(.5, 16), reason: a.name);
      var loudest = 0.0;
      for (var t = 0.0; t < call.seconds; t += 1 / 60) {
        expect(call.at(t), inInclusiveRange(0, 1));
        if (call.at(t) > loudest) loudest = call.at(t);
      }
      expect(loudest, greaterThan(.95), reason: a.name);
      expect(call.at(-1), 0);
      expect(call.at(call.seconds + .1), 0);
    }
  });

  test('every animal moves the way it was drawn', () {
    expect(moveOf(animal('lion')), StageMove.stands);
    expect(moveOf(animal('owl')), StageMove.perches);
    expect(moveOf(animal('gibbon')), StageMove.hangs);
    expect(moveOf(animal('dolphin')), StageMove.drifts);
    expect(moveOf(animal('bee')), StageMove.floats);
    expect({for (final a in animals) moveOf(a)}, StageMove.values.toSet());
    // Names that no animal has would be typing errors.
    expect(specialMoves.keys.toSet().difference({for (final a in animals) a.name}),
        isEmpty);
  });
}
