import 'package:flutter/material.dart';

import '../models/coloring_data.dart';

/// Everything that was painted so far and the stroke under the finger.
class DrawingPainter extends CustomPainter {
  final List<DrawingStroke> strokes;
  final List<Offset> currentPoints;
  final Color currentColor;
  final double currentWidth;
  final bool isEraser;

  const DrawingPainter({
    required this.strokes,
    required this.currentPoints,
    required this.currentColor,
    required this.currentWidth,
    required this.isEraser,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // The strokes get a layer of their own, so that the eraser clears the
    // paint and not the page below it.
    canvas.saveLayer(Offset.zero & size, Paint());

    // Draw completed strokes
    for (final stroke in strokes) {
      _drawStroke(canvas, stroke.points, stroke.color, stroke.strokeWidth,
          stroke.isEraser);
    }

    // Draw current in-progress stroke
    if (currentPoints.isNotEmpty) {
      _drawStroke(canvas, currentPoints, currentColor, currentWidth, isEraser);
    }

    canvas.restore();
  }

  void _drawStroke(Canvas canvas, List<Offset> points, Color color,
      double width, bool eraser) {
    if (points.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..blendMode = eraser ? BlendMode.clear : BlendMode.srcOver;

    if (points.length == 1) {
      // Single dot
      final dotPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill
        ..blendMode = eraser ? BlendMode.clear : BlendMode.srcOver;
      canvas.drawCircle(points.first, width / 2, dotPaint);
      return;
    }

    final path = Path();
    path.moveTo(points.first.dx, points.first.dy);

    // Use quadratic bezier curves for smooth rendering
    for (int i = 1; i < points.length - 1; i++) {
      final midX = (points[i].dx + points[i + 1].dx) / 2;
      final midY = (points[i].dy + points[i + 1].dy) / 2;
      path.quadraticBezierTo(
        points[i].dx,
        points[i].dy,
        midX,
        midY,
      );
    }

    // Draw to the last point
    if (points.length > 1) {
      path.lineTo(points.last.dx, points.last.dy);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant DrawingPainter oldDelegate) => true;
}
