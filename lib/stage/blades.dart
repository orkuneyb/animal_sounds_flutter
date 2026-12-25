import 'dart:math';

import 'package:flutter/material.dart';

import 'stage_model.dart';

/// One blade of grass, grown once and only bent afterwards.
@immutable
class Blade {
  const Blade({
    required this.root,
    required this.tall,
    required this.wide,
    required this.phase,
    required this.color,
  });

  final Offset root;
  final double tall, wide;

  /// Where it is in its own swaying.
  final double phase;
  final Color color;
}

/// Grows blades along the lower edge of [ground], about [apart] from each
/// other and up to [tall] high. The same [seed] grows the same blades.
List<Blade> growBlades(
  Rect ground, {
  required double tall,
  required double apart,
  required List<Color> colors,
  required int seed,
}) {
  if (colors.isEmpty) return const [];
  final random = Random(seed), count = (ground.width / apart).round();
  return [
    for (var i = 0; i < count; i++)
      Blade(
        root: Offset(
          ground.left + (i + random.nextDouble()) * ground.width / count,
          ground.bottom + 6,
        ),
        tall: tall * (.35 + random.nextDouble() * .75),
        wide: apart * (.6 + random.nextDouble() * .65),
        phase: random.nextDouble() * 6,
        color: colors[random.nextInt(colors.length)],
      ),
  ];
}

/// Paints [blades]; the voice of the animal at [animal] blows them aside.
void paintBlades(
  Canvas canvas,
  List<Blade> blades,
  StageModel model,
  Rect animal,
) {
  final middle = animal.center.dx, reach = animal.width * 1.4;
  final paint = Paint();
  for (final blade in blades) {
    final root = blade.root, tall = blade.tall, wide = blade.wide;
    final away = (root.dx - middle) / reach;
    final idle = model.calm
        ? 0.0
        : sin(model.time * 1.7 + blade.phase + root.dx * .012) * .10;
    final push = model.wind * max(.2, .95 - away.abs() * .35);
    final bend = idle + (away >= 0 ? push : -push);
    final tip =
        root + Offset(bend * tall, -tall * (1 - bend.abs() * .28));
    final middleOfBlade =
        Offset.lerp(root, tip, .55)! + Offset(-bend * tall * .20, 0);
    canvas.drawPath(
      Path()
        ..moveTo(root.dx - wide, root.dy)
        ..quadraticBezierTo(
            middleOfBlade.dx - wide * .5, middleOfBlade.dy, tip.dx, tip.dy)
        ..quadraticBezierTo(middleOfBlade.dx + wide * .7, middleOfBlade.dy,
            root.dx + wide, root.dy)
        ..close(),
      paint..color = blade.color,
    );
  }
}

/// A round bush of pointed leaves around the middle of its lower edge, dark
/// behind and light in front. Hides what an animal holds on to.
void paintBush(
  Canvas canvas,
  Rect place,
  List<Color> colors,
  StageModel model,
) {
  final tall = place.height, wide = place.width, root = place.bottomCenter;
  final paint = Paint(), vein = Paint()..style = PaintingStyle.stroke;
  const rows = 3, leaves = 11;
  for (var row = 0; row < rows; row++) {
    final near = row / (rows - 1), color = colors[row % colors.length];
    for (var i = 0; i < leaves; i++) {
      // From the outside in, so that the middle leaves lie on top.
      final at = i.isEven ? i ~/ 2 : leaves - 1 - i ~/ 2;
      final side = (at + (row.isOdd ? .5 : 0)) / (leaves - 1) * 2 - 1;
      final sway = model.calm
          ? 0.0
          : sin(model.time * 1.5 + at + row * 2) * .03 +
              model.wind * .22 * side.sign;
      final angle = side * 1.25 + sway;
      final long = tall * (1.02 - near * .42) * (1 - side.abs() * .22);
      final from = root + Offset(side * wide * .30, tall * (.06 + near * .06));
      final along = Offset(sin(angle), -cos(angle));
      final across = Offset(-along.dy, along.dx) * long * .19;
      final tip = from + along * long, belly = from + along * long * .5;
      canvas
        ..drawPath(
          Path()
            ..moveTo(from.dx, from.dy)
            ..quadraticBezierTo(belly.dx + across.dx * 1.6,
                belly.dy + across.dy * 1.6, tip.dx, tip.dy)
            ..quadraticBezierTo(belly.dx - across.dx * 1.6,
                belly.dy - across.dy * 1.6, from.dx, from.dy),
          paint..color = Color.lerp(color, Colors.black, at.isOdd ? .10 : 0)!,
        )
        ..drawLine(
          from + along * long * .2,
          from + along * long * .8,
          vein
            ..strokeWidth = tall * .012
            ..color = Color.lerp(color, Colors.white, .30)!,
        );
    }
  }
}
