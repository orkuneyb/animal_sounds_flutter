import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'bend.dart';
import 'blades.dart';
import 'scene.dart';
import 'stage_facts.dart';
import 'stage_model.dart';
import 'stage_picture.dart';

/// Paints the animal, bent by the [model], and what holds it: the shadow of
/// one that stands, the plants around a branch, the vine of one that hangs.
class AnimalPainter extends CustomPainter {
  AnimalPainter({
    required this.model,
    required this.picture,
    required this.box,
    required this.move,
    required this.scene,
    required this.place,
  })  : _bend = Bend(model, move, swims: scene.underWater),
        super(repaint: Listenable.merge([model, picture]));

  final StageModel model;
  final StagePicture picture;
  final StageBox box;
  final StageMove move;
  final Scene scene;

  /// Where the animal is when it does not move, without the empty edge of
  /// its picture.
  final Rect place;

  final Bend _bend;

  static const int _columns = 12, _rows = 16;
  static const int _points = (_columns + 1) * (_rows + 1);

  static final Uint16List _triangles = () {
    final corners = <int>[];
    for (var row = 0; row < _rows; row++) {
      for (var column = 0; column < _columns; column++) {
        final here = column + row * (_columns + 1);
        final below = here + _columns + 1;
        corners.addAll([here, here + 1, below, here + 1, below + 1, below]);
      }
    }
    return Uint16List.fromList(corners);
  }();

  final Float32List _at = Float32List(_points * 2);
  final Float32List _from = Float32List(_points * 2);
  /// In front of the cut end of a branch, or of claws that hold on to nothing.
  late final Rect _bush = Rect.fromLTRB(
    place.center.dx - place.width * .44,
    place.bottom - place.height * .28,
    place.center.dx + place.width * .44,
    place.bottom + place.height * .01,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final image = picture.image;
    if (image == null) return;
    _bend.update();
    switch (move) {
      case StageMove.stands || StageMove.floats || StageMove.perches:
        _paintShadow(canvas);
      case StageMove.hangs:
        _paintVine(canvas);
      case StageMove.drifts:
        break;
    }
    _paintAnimal(canvas, image);
    if (move == StageMove.perches) {
      paintBush(canvas, _bush, scene.blades, model);
    }
  }

  void _paintAnimal(Canvas canvas, ui.Image image) {
    final feet = place.bottomCenter, tall = place.height;
    var i = 0;
    for (var row = 0; row <= _rows; row++) {
      for (var column = 0; column <= _columns; column++) {
        final right = column / _columns, down = row / _rows;
        _bend.bend(
          (right - box.middle) / box.height,
          (box.bottom - down) / box.height,
        );
        _from[i] = right * image.width;
        _at[i++] = feet.dx + _bend.x * tall;
        _from[i] = down * image.height;
        _at[i++] = feet.dy - _bend.y * tall;
      }
    }
    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      _at,
      textureCoordinates: _from,
      indices: _triangles,
    );
    final skin = ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      // It is shown larger than it is; better filters would change nothing.
      filterQuality: FilterQuality.low,
    );
    canvas.drawVertices(mesh, BlendMode.srcOver, Paint()..shader = skin);
    mesh.dispose();
    skin.dispose();
  }

  void _paintShadow(Canvas canvas) {
    final away = switch (move) {
      StageMove.floats => .5,
      StageMove.stands => model.lift * .3,
      _ => 0.0,
    };
    final shadow = Rect.fromCenter(
      center: place.bottomCenter,
      width: place.width * (1 - away * .5),
      height: place.height * .10,
    );
    canvas.drawOval(
      shadow,
      Paint()
        ..shader = RadialGradient(colors: [
          Color.fromRGBO(40, 22, 4, .42 * (1 - away)),
          Color.fromRGBO(40, 22, 4, .30 * (1 - away)),
          const Color.fromRGBO(40, 22, 4, 0),
        ], stops: const [
          0,
          .5,
          1,
        ], transform: _Flat(shadow))
            .createShader(shadow),
    );
  }

  /// From above the screen to the hand that holds it.
  void _paintVine(Canvas canvas) {
    final hand = place.topCenter + Offset(0, place.height * .03);
    final swing = Offset(sin(model.calm ? 0 : model.time) * 6, 0);
    final vine = Path()
      ..moveTo(hand.dx, -10)
      ..quadraticBezierTo(hand.dx + swing.dx, hand.dy / 2, hand.dx, hand.dy);
    final wood = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawPath(
          vine,
          wood
            ..strokeWidth = place.height * .035
            ..color = const Color(0xFF3F6B2A))
      ..drawPath(
          vine,
          wood
            ..strokeWidth = place.height * .014
            ..color = const Color(0xFF7FB04A));
  }

  @override
  bool shouldRepaint(AnimalPainter old) =>
      old.model != model ||
      old.picture != picture ||
      old.box != box ||
      old.scene != scene ||
      old.place != place;
}

/// Presses a round gradient flat into an oval.
class _Flat extends GradientTransform {
  const _Flat(this.oval);

  final Rect oval;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final center = oval.center;
    return Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..scaleByDouble(oval.width / oval.height, 1, 1, 1)
      ..translateByDouble(-center.dx, -center.dy, 0, 1);
  }
}
