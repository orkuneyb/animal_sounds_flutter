import 'dart:math';

import 'package:flutter/material.dart';

import 'tones.dart';

/// The end of a board that is cut to an arrow, in the reading direction.
enum PlankEnd { none, start, end }

/// What a board is made of, or painted with.
enum Wood {
  /// The brown of every sign.
  plain(Tones.plankLight, Tones.plank, Tones.plankDark, Tones.bark),

  /// Painted green: the button that goes on.
  green(Color(0xFF47832F), Tones.leafDark, Color(0xFF245A1C),
      Color(0xFF16390F)),

  /// Painted blue: the button that gives something for watching an ad.
  blue(Color(0xFF3C82A4), Color(0xFF2A6A8C), Color(0xFF1F5470),
      Color(0xFF123547));

  const Wood(this._light, this._base, this._dark, this.edge);

  final Color _light, _base, _dark;

  /// The lower side, which lies in the shade.
  final Color edge;

  /// How far down the light from above reaches: letters begin below it.
  static const double _shine = .22;

  Gradient get _paint => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_light, _base, _dark],
        stops: const [0, _shine, 1],
      );

  /// The colour of the board at [down], from 0 at the top to 1.
  Color at(double down) => down < _shine
      ? Color.lerp(_light, _base, down / _shine)!
      : Color.lerp(_base, _dark, (down - _shine) / (1 - _shine))!;
}

/// A board sawn by hand with [child] on it.
class Plank extends StatelessWidget {
  const Plank({
    super.key,
    required this.child,
    this.seed = 1,
    this.wood = Wood.plain,
    this.point = PlankEnd.none,
    this.nails = true,
    this.rim = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 26, vertical: 9),
  });

  final Widget child;

  /// Boards with another seed are sawn a little differently.
  final int seed;
  final Wood wood;
  final PlankEnd point;
  final bool nails;

  /// The white rim of a board that can be tapped, see [Touch]. It lies outside
  /// the board; whoever sets it leaves [PlankPainter.rimWidth] of room.
  final bool rim;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final towardsRight =
        (point == PlankEnd.end) == (Directionality.of(context) == TextDirection.ltr);
    return CustomPaint(
      painter: PlankPainter(
        seed: seed,
        wood: wood,
        tip: point == PlankEnd.none ? 0 : (towardsRight ? 1 : -1),
        nails: nails,
        rim: rim,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// One line of carved letters on a board. A long word shrinks to fit.
class PlankSign extends StatelessWidget {
  const PlankSign(this.text, {super.key, required this.size, this.seed = 3});

  final String text;

  /// The height of the letters where there is room for them.
  final double size;
  final int seed;

  @override
  Widget build(BuildContext context) => Plank(
        seed: seed,
        padding:
            EdgeInsets.symmetric(horizontal: size * .85, vertical: size * .25),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text, maxLines: 1, style: carvedText(size)),
        ),
      );
}

/// Paints the board: shadow, lower edge, wood, grain and two nails.
class PlankPainter extends CustomPainter {
  const PlankPainter({
    this.seed = 1,
    this.wood = Wood.plain,
    this.tip = 0,
    this.nails = true,
    this.rim = false,
  });

  final int seed;
  final Wood wood;

  /// The side that is cut to an arrow: -1 left, 1 right, 0 none.
  final int tip;
  final bool nails, rim;

  static const double rimWidth = 4.5;

  /// No two ends are quite straight.
  Path _shape(Size size) {
    final random = Random(seed), h = size.height, w = size.width;
    double rough() => (random.nextDouble() - .5) * h * .07;
    final cut = min(h * .42, w * .3);
    final left = tip < 0 ? cut : h * .10;
    final right = tip > 0 ? w - cut : w - h * .10;
    final path = Path()
      ..moveTo(left, h * .04)
      ..quadraticBezierTo(w * .5, rough(), right, h * .04);
    if (tip > 0) {
      path
        ..lineTo(w - 1, h * .5 + rough())
        ..lineTo(right, h * .96);
    } else {
      path
        ..quadraticBezierTo(w + rough(), h * .06, w - h * .03, h * .34 + rough())
        ..quadraticBezierTo(w - h * .10, h * .5, w - h * .02, h * .70 + rough())
        ..quadraticBezierTo(w + rough(), h * .95, right, h * .96);
    }
    path.quadraticBezierTo(w * .5, h + rough(), left, h * .96);
    if (tip < 0) {
      path.lineTo(1, h * .5 + rough());
    } else {
      path
        ..quadraticBezierTo(rough(), h * .95, h * .03, h * .68 + rough())
        ..quadraticBezierTo(h * .10, h * .5, h * .02, h * .30 + rough())
        ..quadraticBezierTo(rough(), h * .06, left, h * .04);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final path = _shape(size), h = size.height;
    final edge = path.shift(Offset(0, h * .075));
    if (rim) {
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * rimWidth
        ..strokeJoin = StrokeJoin.round;
      canvas
        ..drawPath(edge.shift(const Offset(0, 4)), line..color = Tones.shadow)
        ..drawPath(edge, line..color = Colors.white)
        ..drawPath(path, line);
    } else {
      canvas.drawPath(
          path.shift(Offset(0, h * .13)), Paint()..color = Tones.shadow);
    }
    canvas
      ..drawPath(edge, Paint()..color = wood.edge)
      ..drawPath(
        path,
        Paint()..shader = wood._paint.createShader(Offset.zero & size),
      )
      ..save()
      ..clipPath(path);
    _paintGrain(canvas, size);
    canvas.restore();
    if (nails) _paintNails(canvas, size);
  }

  void _paintGrain(Canvas canvas, Size size) {
    final random = Random(seed * 7 + 3), h = size.height, w = size.width;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 5; i++) {
      final y = h * (.14 + i * .18 + random.nextDouble() * .05);
      final bow = (random.nextDouble() - .5) * h * .16;
      line
        ..color = i.isEven
            ? Tones.bark.withValues(alpha: .22)
            : Tones.carved.withValues(alpha: .12)
        ..strokeWidth = h * (.02 + random.nextDouble() * .025);
      canvas.drawPath(
        Path()
          ..moveTo(-4, y)
          ..cubicTo(w * .3, y + bow, w * .6, y - bow, w + 4, y + bow * .4),
        line,
      );
    }
  }

  void _paintNails(Canvas canvas, Size size) {
    final h = size.height, w = size.width;
    for (final x in [
      tip < 0 ? h * .5 : h * .24,
      tip > 0 ? w - h * .5 : w - h * .24,
    ]) {
      canvas
        ..drawCircle(Offset(x, h * .5 + 1), h * .055,
            Paint()..color = const Color(0x88301808))
        ..drawCircle(Offset(x, h * .5), h * .05,
            Paint()..color = const Color(0xFFE2D6C4));
    }
  }

  @override
  bool shouldRepaint(PlankPainter old) =>
      old.seed != seed ||
      old.wood != wood ||
      old.tip != tip ||
      old.nails != nails ||
      old.rim != rim;
}
