import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// A round spot that is dense in the middle and gone at its edge: the shadow
/// below an animal, a cloud of dust.
///
/// Each is drawn once and copied from then on. A gradient would be worked out
/// anew for every one of them in every frame, and one that passed the edge of
/// the screen brought down the emulator that draws without a graphics card.
abstract final class SoftSpot {
  static final ui.Image _shadow = _draw(
    const [Color(0x6B281604), Color(0x4D281604), Color(0x00281604)],
    const [0, .5, 1],
  );

  /// White, to be coloured.
  static final ui.Image _dust = _draw(
    const [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
    const [.25, 1],
  );

  static const double _side = 96;

  static ui.Image _draw(List<Color> colors, List<double> stops) {
    const middle = Offset(_side / 2, _side / 2);
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawCircle(
      middle,
      _side / 2,
      Paint()..shader = ui.Gradient.radial(middle, _side / 2, colors, stops),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(_side.toInt(), _side.toInt());
    picture.dispose();
    return image;
  }

  /// The shadow of an animal, pressed flat into [place]. Its [strength] is
  /// less than 1 when the animal is in the air.
  static void shadow(Canvas canvas, Rect place, {double strength = 1}) =>
      _paint(
        canvas,
        _shadow,
        place,
        Paint()..color = Color.fromRGBO(0, 0, 0, strength),
      );

  static void dust(Canvas canvas, Offset middle, double radius, Color color) =>
      _paint(
        canvas,
        _dust,
        Rect.fromCircle(center: middle, radius: radius),
        Paint()..colorFilter = ColorFilter.mode(color, BlendMode.srcIn),
      );

  static void _paint(Canvas canvas, ui.Image image, Rect place, Paint paint) =>
      canvas.drawImageRect(
        image,
        const Rect.fromLTWH(0, 0, _side, _side),
        place,
        paint..filterQuality = FilterQuality.low,
      );
}
