import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'reveal_model.dart';

/// Takes the colours out of an animal and leaves it pale, as it waits for the
/// brush.
const ColorFilter paleAnimal = ColorFilter.matrix([
  .15, .30, .06, 0, 122, //
  .15, .30, .06, 0, 122, //
  .15, .30, .06, 0, 122, //
  0, 0, 0, 1, 0, //
]);

/// The animal in its own colours, as far as the brush has been. Where the
/// picture is empty no paint can be seen, so a child cannot paint beside it.
class RevealPainter extends CustomPainter {
  RevealPainter({required this.model, required this.picture, required this.rest})
      : super(repaint: Listenable.merge([model, rest]));

  final RevealModel model;
  final ui.Image picture;

  /// How far the parts that are still covered have opened by themselves.
  final Animation<double> rest;

  @override
  void paint(Canvas canvas, Size size) {
    final room = Offset.zero & size;
    final whole = Offset.zero &
        Size(picture.width.toDouble(), picture.height.toDouble());
    if (rest.value < 1 && model.touched) {
      canvas.saveLayer(room, Paint());
      if (model.mask case final mask?) {
        canvas.drawImageRect(
          mask,
          Offset.zero & Size.square(RevealModel.maskSide.toDouble()),
          room,
          Paint()..filterQuality = FilterQuality.low,
        );
      }
      canvas
        ..save()
        ..clipRect(room)
        ..scale(size.width);
      RevealModel.drawPieces(canvas, model.pieces);
      canvas
        ..restore()
        ..drawImageRect(
          picture,
          whole,
          room,
          Paint()
            ..blendMode = BlendMode.srcIn
            ..filterQuality = FilterQuality.medium,
        )
        ..restore();
    }
    if (rest.value > 0) {
      canvas.drawImageRect(
        picture,
        whole,
        room,
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, rest.value)
          ..filterQuality = FilterQuality.medium,
      );
    }
  }

  @override
  bool shouldRepaint(RevealPainter old) =>
      old.picture != picture || old.model != model || old.rest != rest;
}

/// The finished animal on white paper, as a file for the gallery.
Future<ui.Image> paintingOf(ui.Image picture) {
  const paper = Size(600, 720), side = 560.0;
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..drawRect(Offset.zero & paper, Paint()..color = Colors.white)
    ..drawImageRect(
      picture,
      Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
      Rect.fromCenter(
          center: paper.center(Offset.zero), width: side, height: side),
      Paint()..filterQuality = FilterQuality.medium,
    );
  return recorder
      .endRecording()
      .toImage(paper.width.round(), paper.height.round());
}
