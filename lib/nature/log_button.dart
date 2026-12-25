import 'dart:math';

import 'package:flutter/material.dart';

import '../widgets/pressable.dart';
import 'tones.dart';

/// Every small round button of 2.0: a slice of a trunk with its rings.
///
/// It may look smaller than a finger needs, but it never feels so: the place
/// to tap is at least [_leastTarget] wide and high.
class LogButton extends StatelessWidget {
  const LogButton({
    super.key,
    required this.size,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Tones.bark,
  });

  /// The width of the slice that is drawn.
  final double size;
  final IconData icon;

  /// Read by screen readers.
  final String label;

  /// Without it the sign on the slice is faint.
  final VoidCallback? onTap;
  final Color color;

  static const double _leastTarget = 48;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        semanticLabel: label,
        child: SizedBox.square(
          dimension: max(size, _leastTarget),
          child: Center(
            child: CustomPaint(
              painter: const LogPainter(),
              child: SizedBox.square(
                dimension: size,
                child: Icon(icon,
                    size: size * .54,
                    color: onTap == null
                        ? color.withValues(alpha: .30)
                        : color),
              ),
            ),
          ),
        ),
      );
}

/// Paints the slice: shadow, bumpy bark, pale wood and three rings.
class LogPainter extends CustomPainter {
  const LogPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero), radius = size.shortestSide / 2;
    final bark = Path();
    const corners = 40;
    for (var i = 0; i < corners; i++) {
      final angle = i / corners * 2 * pi;
      final reach = radius * (.975 + .03 * sin(angle * 9 + 1));
      final point = center + Offset(cos(angle), sin(angle)) * reach;
      i == 0
          ? bark.moveTo(point.dx, point.dy)
          : bark.lineTo(point.dx, point.dy);
    }
    canvas
      ..drawCircle(center + Offset(0, radius * .14), radius,
          Paint()..color = Tones.shadow)
      ..drawPath(bark..close(), Paint()..color = Tones.plankDark)
      ..drawCircle(center, radius * .84, Paint()..color = Tones.heartwood);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * .035
      ..color = Tones.ring;
    for (final share in const [.70, .55, .38]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: center + Offset(radius * .04, -radius * .02),
          width: radius * 2 * share,
          height: radius * 1.94 * share,
        ),
        ring,
      );
    }
  }

  @override
  bool shouldRepaint(LogPainter old) => false;
}
