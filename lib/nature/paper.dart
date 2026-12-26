import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../widgets/pressable.dart';
import 'tones.dart';
import 'touch.dart';

/// The kraft paper of the explorer's notebook: the album and the Today page.
class KraftPaper extends StatelessWidget {
  const KraftPaper({super.key, required this.child});

  /// The paper itself, and what is written on it with a pencil.
  static const Color color = Color(0xFFD8AE78);
  static const Color pencil = Color(0xFF9A6A36);

  /// For small letters: dark enough to be read on the paper.
  static const Color ink = Color(0xFF613A18);

  /// A shape that is not filled in yet.
  static const Color faint = Color(0xFFCBA06A);

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: color,
        child: CustomPaint(
          painter: const _FibrePainter(),
          child: Stirring(child: child),
        ),
      );
}

/// Fibres and specks. They are drawn once on a small piece that repeats:
/// drawing every one of them in every frame would slow a weak phone down.
class _FibrePainter extends CustomPainter {
  const _FibrePainter();

  static const int _side = 256;

  static final Shader _fibres = _drawPiece();

  static Shader _drawPiece() {
    final recorder = ui.PictureRecorder(), canvas = Canvas(recorder);
    final random = Random(2), line = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < _side * _side / 520; i++) {
      final from =
          Offset(random.nextDouble() * _side, random.nextDouble() * _side);
      final angle = random.nextDouble() * pi;
      final way =
          Offset(cos(angle), sin(angle)) * (2 + random.nextDouble() * 7);
      line
        ..color = (i.isEven ? const Color(0xFF8C5A28) : Colors.white)
            .withValues(alpha: .05 + random.nextDouble() * .10)
        ..strokeWidth = .6 + random.nextDouble() * .9;
      // One that leaves the piece goes on at the other side.
      for (final dx in const [-_side, 0, _side]) {
        for (final dy in const [-_side, 0, _side]) {
          final start = from + Offset(dx.toDouble(), dy.toDouble());
          canvas.drawLine(start, start + way, line);
        }
      }
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(_side, _side);
    picture.dispose();
    return ImageShader(image, TileMode.repeated, TileMode.repeated,
        Matrix4.identity().storage);
  }

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Offset.zero & size, Paint()..shader = _fibres);

  @override
  bool shouldRepaint(_FibrePainter old) => false;
}

/// A lighter sheet with torn edges, held by two nails, lying on the paper.
class PaperSheet extends StatelessWidget {
  const PaperSheet({
    super.key,
    required this.child,
    this.seed = 1,
    this.rim = false,
    this.padding = const EdgeInsets.fromLTRB(18, 18, 18, 16),
  });

  final Widget child;

  /// Sheets with another seed are torn a little differently.
  final int seed;

  /// The white rim of a sheet that can be tapped, see [Touch].
  final bool rim;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: SheetPainter(seed, rim: rim),
        child: Padding(padding: padding, child: child),
      );
}

class SheetPainter extends CustomPainter {
  const SheetPainter(this.seed, {this.rim = false});

  final int seed;
  final bool rim;

  static const Color color = Color(0xFFFFF6E0);

  static Path _torn(Size size, int seed) {
    final random = Random(seed);
    double rough() => random.nextDouble() * 2.6;
    const step = 22.0;
    final path = Path()..moveTo(rough(), rough());
    for (var x = step; x < size.width - step / 2; x += step) {
      path.lineTo(x, rough());
    }
    path.lineTo(size.width - rough(), rough());
    for (var y = step; y < size.height - step / 2; y += step) {
      path.lineTo(size.width - rough(), y);
    }
    path.lineTo(size.width - rough(), size.height - rough());
    for (var x = size.width - step; x > step / 2; x -= step) {
      path.lineTo(x, size.height - rough());
    }
    path.lineTo(rough(), size.height - rough());
    for (var y = size.height - step; y > step / 2; y -= step) {
      path.lineTo(rough(), y);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _torn(size, seed);
    canvas
      ..drawPath(
          path.shift(const Offset(1, 3)), Paint()..color = Tones.shadow)
      ..drawPath(path, Paint()..color = color);
    if (rim) {
      canvas.drawPath(
          _torn(size, seed),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8
            ..strokeJoin = StrokeJoin.round
            ..color = Colors.white);
    }
    _paintNails(canvas, size.width);
  }

  static void _paintNails(Canvas canvas, double width) {
    for (final x in [11.0, width - 11]) {
      canvas
        ..drawCircle(
            Offset(x, 11), 3.4, Paint()..color = const Color(0x66301808))
        ..drawCircle(Offset(x, 10), 3, Paint()..color = Tones.plankDark);
    }
  }

  @override
  bool shouldRepaint(SheetPainter old) => old.seed != seed;
}

/// The outline of a [PaperSheet] for the windows of Material: the theme gives
/// it to all of them.
class TornPaper extends ShapeBorder {
  const TornPaper({this.seed = 6, this.untilEdge = false});

  final int seed;

  /// The sheet goes on below the edge of the screen.
  final bool untilEdge;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final size =
        untilEdge ? Size(rect.width, rect.height + 8) : rect.size;
    final torn = SheetPainter._torn(size, seed).shift(rect.topLeft);
    return untilEdge
        ? Path.combine(PathOperation.intersect, torn, Path()..addRect(rect))
        : torn;
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas
      ..save()
      ..translate(rect.left, rect.top);
    SheetPainter._paintNails(canvas, rect.width);
    canvas.restore();
  }

  @override
  ShapeBorder scale(double t) => this;

  @override
  bool operator ==(Object other) =>
      other is TornPaper && other.seed == seed && other.untilEdge == untilEdge;

  @override
  int get hashCode => Object.hash(seed, untilEdge);
}

/// A small card cut out of the same paper, without nails: for things that
/// stand in rows. With [onTap] it can be pressed and has the white rim of
/// [Touch]; so has a [raised] one, on which something else takes the tap.
class PaperTile extends StatelessWidget {
  const PaperTile({
    super.key,
    required this.child,
    this.onTap,
    this.label,
    this.color = SheetPainter.color,
    this.edge,
    this.raised = false,
    this.padding = const EdgeInsets.all(5),
  });

  static const double radius = 14;

  final Widget child;
  final VoidCallback? onTap;

  /// Read by screen readers in place of what is on the tile.
  final String? label;
  final Color color;

  /// The colour of a line around it.
  final Color? edge;
  final bool raised;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final rim = edge ?? (raised || onTap != null ? Colors.white : null);
    final tile = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(color: Tones.shadow, offset: Offset(0, 3)),
        ],
      ),
      foregroundDecoration: rim == null
          ? null
          : BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: rim, width: 4),
            ),
      child: child,
    );
    return onTap == null
        ? tile
        : Pressable(semanticLabel: label, onTap: onTap, child: tile);
  }
}

/// Words written on paper.
TextStyle inkText(double size, {Color color = Tones.bark}) =>
    carvedText(size, color: color, relief: false);

/// Whole sentences on paper: thinner letters with more room between the lines.
TextStyle readText(double size, {Color color = KraftPaper.ink}) =>
    inkText(size, color: color)
        .copyWith(fontWeight: FontWeight.w700, height: 1.35);
