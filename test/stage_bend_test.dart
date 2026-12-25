import 'dart:io';

import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/stage/bend.dart';
import 'package:animal_sounds_flutter/stage/scene.dart';
import 'package:animal_sounds_flutter/stage/stage_facts.dart';
import 'package:animal_sounds_flutter/stage/stage_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Every frame of a hop and a loud second, for every move.
  void watch(StageMove move, void Function(Bend bend) look,
      {bool calm = false, bool swims = false}) {
    final model = StageModel()..calm = calm;
    final bend = Bend(model, move, swims: swims);
    for (var i = 0; i < 40; i++) {
      model.tick(1 / 60);
    }
    model
      ..hop()
      ..call(CallLevels('z' * 30));
    for (var i = 0; i < 120; i++) {
      model.tick(1 / 60);
      bend.update();
      look(bend);
    }
  }

  test('feet, branches and hands stay where they are', () {
    for (final (move, up) in [
      (StageMove.perches, 0.0),
      (StageMove.hangs, 1.0),
      (StageMove.drifts, 0.0),
    ]) {
      watch(move, (bend) {
        for (final side in [-.4, 0.0, .4]) {
          if (move == StageMove.hangs && side != 0) continue;
          bend.bend(side, up);
          expect(bend.x, closeTo(side, .001), reason: move.name);
          expect(bend.y, closeTo(up, .001), reason: move.name);
        }
      });
    }
  });

  test('nothing is torn off: no point goes further than its hop', () {
    for (final move in StageMove.values) {
      for (final swims in [true, false]) {
        watch(move, swims: swims, (bend) {
          for (var side = -.5; side <= .5; side += .1) {
            for (var up = 0.0; up <= 1; up += .1) {
              bend.bend(side, up);
              expect((bend.x - side).abs(), lessThan(.30), reason: move.name);
              expect((bend.y - up).abs(), lessThan(.32), reason: move.name);
            }
          }
        });
      }
    }
  });

  test('every move is one that can be seen', () {
    for (final move in StageMove.values) {
      var most = 0.0;
      watch(move, (bend) {
        final up = move == StageMove.hangs ? 0.0 : 1.0;
        bend.bend(.2, up);
        final gone = (bend.x - .2).abs() + (bend.y - up).abs();
        if (gone > most) most = gone;
      });
      expect(most, greaterThan(.08), reason: move.name);
    }
  });

  test('with reduced motion no point moves', () {
    for (final move in StageMove.values) {
      final seen = <(double, double)>{};
      watch(move, calm: true, (bend) {
        bend.bend(.3, .8);
        seen.add((bend.x, bend.y));
      });
      expect(seen, hasLength(1), reason: move.name);
    }
  });

  test('fish are below the water and gulls above it', () {
    Scene at(String name) => Scene.of(
        AnimalRepository.animals.singleWhere((a) => a.name == name));
    expect(at('shark'), Scene.deep);
    expect(at('seagull'), Scene.shore);
    expect(at('lion'), Scene.savanna);
    final used = {for (final a in AnimalRepository.animals) Scene.of(a)};
    expect(used, Scene.values.toSet());
    for (final animal in AnimalRepository.animals) {
      expect(Scene.of(animal).home, animal.home);
      if (moveOf(animal) == StageMove.floats &&
          animal.home == AnimalHome.sea) {
        expect(Scene.of(animal).underWater, isTrue, reason: animal.name);
      }
    }
  });

  testWidgets('every scene has its landscape, wide enough for a tablet',
      (tester) async {
    await tester.runAsync(() async {
      final files = Directory('assets/scenes').listSync().map(
          (file) => file.path.split(Platform.pathSeparator).last);
      expect(files, unorderedEquals([
        for (final scene in Scene.values) '${scene.name}.webp',
      ]));
      for (final scene in Scene.values) {
        final bytes = await rootBundle.load(scene.picture);
        final picture = await decodeImageFromList(bytes.buffer.asUint8List());
        expect((picture.width, picture.height), (2016, 1134),
            reason: scene.name);
        picture.dispose();
      }
    });
  });
}
