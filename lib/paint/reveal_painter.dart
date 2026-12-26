import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'reveal_model.dart';

/// The animal in its own colours, as far as the brush has been. Where the
/// picture is empty no paint can be seen, so a child cannot paint beside it.
///
/// It draws pictures and lines only and needs no layer of its own: that would
/// cost a phone without a fast graphics card half of its frames.
class RevealPainter extends CustomPainter {
  RevealPainter({required this.model, required this.rest})
      : super(repaint: Listenable.merge([model, rest]));

  final RevealModel model;

  /// How far the parts that are still covered have opened by themselves.
  final Animation<double> rest;

  @override
  void paint(Canvas canvas, Size size) {
    final picture = model.picture;
    if (picture == null) return;
    final room = Offset.zero & size, whole = RevealModel.wholeOf(picture);
    if (rest.value < 1) {
      if (model.uncovered case final uncovered?) {
        canvas.drawImageRect(uncovered, RevealModel.wholeOf(uncovered), room,
            Paint()..filterQuality = FilterQuality.medium);
      }
      if (model.pieces.isNotEmpty) {
        // The brush is dipped into the picture itself.
        final colours = ui.ImageShader(
          picture,
          TileMode.decal,
          TileMode.decal,
          Matrix4.diagonal3Values(1 / picture.width, 1 / picture.height, 1)
              .storage,
          filterQuality: FilterQuality.medium,
        );
        canvas
          ..save()
          ..scale(size.width);
        RevealModel.drawPieces(
            canvas, model.pieces, Paint()..shader = colours);
        canvas.restore();
        colours.dispose();
      }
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
      old.model != model || old.rest != rest;
}

/// The finished animal in its [landscape], as a file for the gallery; on
/// white paper if there is none.
Future<ui.Image> paintingOf(ui.Image picture, {ui.Image? landscape}) {
  const paper = Size(480, 576), side = 450.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & paper, Paint()..color = Colors.white);
  if (landscape != null) {
    paintImage(
      canvas: canvas,
      rect: Offset.zero & paper,
      image: landscape,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
    );
  }
  canvas.drawImageRect(
    picture,
    RevealModel.wholeOf(picture),
    Rect.fromCenter(
        center: paper.center(Offset.zero), width: side, height: side),
    Paint()..filterQuality = FilterQuality.medium,
  );
  return recorder
      .endRecording()
      .toImage(paper.width.round(), paper.height.round());
}
