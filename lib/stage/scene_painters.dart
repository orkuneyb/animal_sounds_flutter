import 'dart:math';

import 'package:flutter/material.dart';

import 'blades.dart';
import 'scene.dart';
import 'stage_model.dart';

/// The voice behind the animal: waves that leave its mouth, or one still ring
/// of light when motion is reduced.
class VoicePainter extends CustomPainter {
  VoicePainter({required this.model, required this.animal})
      : super(repaint: model);

  final StageModel model;
  final Rect animal;

  static const _light = Color(0xFFFFF6D6);

  @override
  void paint(Canvas canvas, Size size) {
    final tall = animal.height;
    final wave = Paint()..style = PaintingStyle.stroke;
    if (model.calm) {
      if (model.level < .02) return;
      canvas.drawCircle(
        animal.center,
        max(tall, animal.width) * .58,
        wave
          ..strokeWidth = tall * .05
          ..color = _light.withValues(alpha: .85 * model.level),
      );
      return;
    }
    final mouth = animal.topCenter + Offset(tall * .08, tall * .28);
    for (final ring in model.rings) {
      canvas.drawCircle(
        mouth,
        tall * (.34 + ring * .95),
        wave
          ..strokeWidth = tall * .055 * (1 - ring)
          ..color = _light.withValues(alpha: .62 * (1 - ring)),
      );
    }
  }

  @override
  bool shouldRepaint(VoicePainter old) =>
      old.model != model || old.animal != animal;
}

/// What is in front of the animal: plants at the lower edge that give way to
/// the voice, and dust, leaves and seeds in the air.
class ForegroundPainter extends CustomPainter {
  ForegroundPainter({
    required this.model,
    required this.scene,
    required this.animal,
    required this.size,
  })  : _blades = growBlades(
          Offset.zero & size,
          tall: min(size.height * .20, 120) * scene.bladeHeight,
          apart: 5.2,
          colors: scene.blades,
          seed: 21,
        ),
        super(repaint: model);

  final StageModel model;
  final Scene scene;
  final Rect animal;
  final Size size;
  final List<Blade> _blades;

  /// A cloud of dust one pixel wide; only its strength changes.
  late final Shader _puff = RadialGradient(
    colors: [scene.dust, scene.dust.withValues(alpha: 0)],
    stops: const [.25, 1],
  ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));

  @override
  void paint(Canvas canvas, Size size) {
    for (final bit in model.bits) {
      _paintBit(canvas, bit);
    }
    paintBlades(canvas, _blades, model, animal);
  }

  void _paintBit(Canvas canvas, Bit bit) {
    final tall = animal.height, age = bit.age;
    // Bubbles go up, dust settles.
    final rise = scene.underWater ? age * .35 : 0.0;
    final place = animal.bottomCenter +
        Offset(bit.x * tall, (bit.y - rise) * tall);
    final fade = (age < .15 ? age / .15 : 1 - (age - .15) / .85).clamp(0.0, 1.0);
    switch (bit.kind) {
      case BitKind.dust when scene.underWater:
        _paintBubble(canvas, place, bit.size * tall * (.5 + age * .2), fade);
      case BitKind.dust:
        canvas
          ..save()
          ..translate(place.dx, place.dy)
          ..scale(bit.size * tall * (.9 + age * 1.5))
          ..drawCircle(
            Offset.zero,
            1,
            Paint()
              ..shader = _puff
              ..color = Color.fromRGBO(0, 0, 0, .75 * fade),
          )
          ..restore();
      case BitKind.leaf:
        if (scene.leaves.isEmpty) return;
        final reach = bit.size * tall * 1.7;
        canvas
          ..save()
          ..translate(place.dx, place.dy)
          ..rotate(bit.turn)
          ..drawPath(
            Path()
              ..moveTo(-reach, 0)
              ..quadraticBezierTo(0, -reach * .8, reach, 0)
              ..quadraticBezierTo(0, reach * .8, -reach, 0),
            Paint()
              ..color = scene.leaves[bit.size > .032 ? 0 : 1]
                  .withValues(alpha: min(1, fade * 1.6)),
          )
          ..restore();
      case BitKind.seed:
        canvas.drawCircle(
          place,
          max(1.4, bit.size * tall),
          Paint()..color = Color.fromRGBO(255, 250, 225, .75 * fade),
        );
    }
  }

  void _paintBubble(Canvas canvas, Offset place, double size, double fade) {
    canvas
      ..drawCircle(
        place,
        size,
        Paint()..color = scene.dust.withValues(alpha: .28 * fade),
      )
      ..drawCircle(
        place,
        size,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = scene.dust.withValues(alpha: .85 * fade),
      )
      ..drawCircle(
        place - Offset(size, size) * .36,
        size * .2,
        Paint()..color = Color.fromRGBO(255, 255, 255, .9 * fade),
      );
  }

  @override
  bool shouldRepaint(ForegroundPainter old) =>
      old.model != model ||
      old.scene != scene ||
      old.animal != animal ||
      old.size != size;
}
