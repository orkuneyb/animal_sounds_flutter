import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/stage/blades.dart';
import 'package:animal_sounds_flutter/stage/stage_facts.dart';
import 'package:animal_sounds_flutter/stage/stage_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The grass is one mesh for speed. It has to look like the round blades.
void main() {
  const size = Size(360, 640);
  const animal = Rect.fromLTWH(80, 200, 200, 340);
  final blades = growBlades(Offset.zero & size,
      tall: 110,
      apart: 5.2,
      colors: const [Color(0xFF4E9A35), Color(0xFF6DB046), Color(0xFF8CCB5E)],
      seed: 21);

  Future<ByteData> paint(void Function(Canvas canvas) draw) async {
    final recorder = ui.PictureRecorder();
    draw(Canvas(recorder));
    final image = await recorder.endRecording().toImage(360, 640);
    return (await image.toByteData())!;
  }

  for (final (name, voice) in [('still', false), ('in the wind', true)]) {
    test('the mesh covers what round blades cover, $name', () async {
      final model = StageModel();
      if (voice) model.call(CallLevels('9' * 200));
      for (var i = 0; i < 40; i++) {
        model.tick(1 / 60);
      }
      expect(model.wind, voice ? greaterThan(.2) : 0);
      final mesh =
          await paint((canvas) => Grass(blades).paint(canvas, model, animal));
      final round = await paint((canvas) {
        for (final blade in blades) {
          final (tip, belly) = blade.bent(model, animal);
          canvas.drawPath(
            Path()
              ..moveTo(blade.root.dx - blade.wide, blade.root.dy)
              ..quadraticBezierTo(
                  belly.dx - blade.wide * .5, belly.dy, tip.dx, tip.dy)
              ..quadraticBezierTo(belly.dx + blade.wide * .7, belly.dy,
                  blade.root.dx + blade.wide, blade.root.dy),
            Paint()..color = blade.color,
          );
        }
      });
      var painted = 0, wrong = 0;
      for (var i = 0; i < mesh.lengthInBytes; i += 4) {
        if (round.getUint8(i + 3) > 128) painted++;
        var far = 0;
        for (var c = 0; c < 4; c++) {
          final d = (round.getUint8(i + c) - mesh.getUint8(i + c)).abs();
          if (d > far) far = d;
        }
        if (far > 110) wrong++;
      }
      expect(painted, greaterThan(8000));
      expect(wrong / painted, lessThan(.05));
      model.dispose();
    });
  }

  test('no blades, no mesh', () async {
    final model = StageModel();
    final data =
        await paint((canvas) => Grass(const []).paint(canvas, model, animal));
    expect(data.buffer.asUint8List().every((byte) => byte == 0), isTrue);
    model.dispose();
  });
}
