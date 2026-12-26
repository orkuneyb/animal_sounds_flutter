import 'dart:math';

import 'package:flutter/material.dart';

import '../widgets/pressable.dart';
import 'tones.dart';
import 'touch.dart';

/// Every round button of 2.0: a slice of a trunk with its rings, in the white
/// rim that all things to tap have, see [Touch].
class LogButton extends StatelessWidget {
  const LogButton({
    super.key,
    required this.size,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Tones.bark,
  }) : forParents = false;

  /// One for grown-ups at the edge of a page: smaller and without the rim, so
  /// that it does not call a child.
  const LogButton.forParents({
    super.key,
    required this.size,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Tones.bark,
  }) : forParents = true;

  final bool forParents;

  /// The width of it all; never less than [Touch.least] for a child.
  final double size;
  final IconData icon;

  /// Read by screen readers.
  final String label;

  /// Without it the sign on the slice is faint.
  final VoidCallback? onTap;
  final Color color;

  static const double _leastForParents = 48;

  @override
  Widget build(BuildContext context) {
    final sign = Icon(
      icon,
      size: max(size, forParents ? 0 : Touch.least) * .54,
      color: onTap == null ? color.withValues(alpha: .30) : color,
    );
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: SizedBox.square(
        dimension: max(size, forParents ? _leastForParents : Touch.least),
        child: forParents
            ? Center(
                child: CustomPaint(
                  painter: const LogPainter(),
                  child: SizedBox.square(dimension: size, child: sign),
                ),
              )
            : TouchFrame.round(
                rim: 4,
                ground: Tones.plankDark,
                // Nothing to tap while there is nothing to do.
                rimColor: onTap == null ? Tones.plankDark : Colors.white,
                child: CustomPaint(
                  painter: const LogPainter(shadow: false),
                  child: Center(child: sign),
                ),
              ),
      ),
    );
  }
}

/// Paints the slice: shadow, bumpy bark, pale wood and three rings.
class LogPainter extends CustomPainter {
  const LogPainter({this.shadow = true});

  final bool shadow;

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
    if (shadow) {
      canvas.drawCircle(center + Offset(0, radius * .14), radius,
          Paint()..color = Tones.shadow);
    }
    canvas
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
  bool shouldRepaint(LogPainter old) => old.shadow != shadow;
}
