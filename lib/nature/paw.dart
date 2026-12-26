import 'package:flutter/material.dart';

import 'tones.dart';

/// The print of a paw that fills [box]: one pad and four toes.
Path pawPath(Rect box) {
  Offset at(double x, double y) =>
      Offset(box.left + box.width * x, box.top + box.height * y);
  Rect toe(double x, double y, double width, double height) =>
      Rect.fromCenter(
        center: at(x, y),
        width: box.width * width,
        height: box.height * height,
      );

  final path = Path()..moveTo(at(.5, .44).dx, at(.5, .44).dy);
  void curve(Offset a, Offset b, Offset end) =>
      path.cubicTo(a.dx, a.dy, b.dx, b.dy, end.dx, end.dy);
  curve(at(.70, .44), at(.92, .74), at(.82, .90));
  curve(at(.74, 1.03), at(.60, .94), at(.5, .94));
  curve(at(.40, .94), at(.26, 1.03), at(.18, .90));
  curve(at(.08, .74), at(.30, .44), at(.5, .44));
  return path
    ..close()
    ..addOval(toe(.12, .42, .20, .27))
    ..addOval(toe(.36, .17, .22, .31))
    ..addOval(toe(.64, .17, .22, .31))
    ..addOval(toe(.88, .42, .20, .27));
}

/// Paints a paw print. With an [edge] it stands out from the ground like a
/// button: a white rim, a darker side and a shadow.
class PawPainter extends CustomPainter {
  const PawPainter(this.color, {this.edge});

  final Color color;
  final Color? edge;

  @override
  void paint(Canvas canvas, Size size) {
    final path = pawPath(Offset.zero & size);
    final edge = this.edge;
    if (edge != null) {
      canvas
        ..drawPath(path.shift(Offset(0, size.height * .10)),
            Paint()..color = Tones.shadow)
        ..drawPath(
            path.shift(Offset(0, size.height * .055)), Paint()..color = edge)
        ..drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = size.width * .07
            ..strokeJoin = StrokeJoin.round
            ..color = Colors.white,
        );
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(PawPainter old) => old.color != color || old.edge != edge;
}

/// The paw that makes an animal call, [size] wide, with a sign on its pad.
class PawFace extends StatelessWidget {
  const PawFace({
    super.key,
    required this.size,
    this.icon = Icons.volume_up_rounded,
    this.color = Tones.paw,
    this.edge = Tones.pawDark,
  });

  final double size;
  final IconData icon;
  final Color color;

  /// Without it the paw lies flat and has no rim: nothing to tap.
  final Color? edge;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: PawPainter(color, edge: edge),
        child: SizedBox(
          width: size,
          height: size * .94,
          child: Align(
            alignment: const Alignment(0, .58),
            child: Icon(icon, color: Colors.white, size: size * .36),
          ),
        ),
      );
}
