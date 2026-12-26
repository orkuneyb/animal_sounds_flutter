import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// An animal that comes out from under the brush: which part of it was
/// uncovered, and the paint itself.
///
/// All places are shares of the square picture of the animal, from 0 to 1.
///
/// Finished lines are kept as one picture, [uncovered]. What a frame costs
/// does not grow with the time a child paints. How much is open is counted on
/// a small grid here; nothing is ever read back from the screen.
class RevealModel extends ChangeNotifier {
  /// The width of the brush: thick, as a small hand needs it.
  static const double brush = .17;

  /// With so much of the animal open the rest opens by itself. The last spots
  /// are the ones a small child does not see any more.
  static const double enough = .85;

  static const int _grid = 48;

  /// The side of the kept pictures; those of the animals are as large.
  static const int side = 512;

  /// So many pieces of a line are drawn anew in a frame at most.
  static const int _mostPieces = 48;

  /// 0 beside the animal, 1 where it is covered, 2 where it is open.
  final Uint8List _cells = Uint8List(_grid * _grid);
  int _all = 0, _open = 0;

  /// The animal in its colours; without it nothing can be uncovered.
  ui.Image? _picture;

  /// Where the brush has been, and what it brought out there.
  ui.Image? _mask, _uncovered;
  final List<(Offset, Offset)> _pieces = [];

  ui.Image? get picture => _picture;
  ui.Image? get uncovered => _uncovered;

  /// The pieces of lines that are not in [uncovered] yet.
  List<(Offset, Offset)> get pieces => _pieces;

  /// How much of the animal is open, from 0 to 1.
  double get share => _all == 0 ? 0 : _open / _all;

  bool get touched => _pieces.isNotEmpty || _mask != null;

  bool _gone = false;

  @override
  void dispose() {
    _gone = true;
    _mask?.dispose();
    _uncovered?.dispose();
    _picture?.dispose();
    super.dispose();
  }

  /// Takes the [picture] to uncover and learns from its opacity where the
  /// animal is.
  Future<void> learn(ui.Image picture) async {
    // Whoever holds the picture may let it go at any time.
    _picture?.dispose();
    final own = _picture = picture.clone();
    notifyListeners();
    final reading = own.clone();
    try {
      final data = await reading.toByteData();
      if (data != null && !_gone) {
        learnFrom(data, reading.width, reading.height);
      }
    } finally {
      reading.dispose();
    }
  }

  @visibleForTesting
  void learnFrom(ByteData pixels, int width, int height) {
    _all = 0;
    for (var row = 0; row < _grid; row++) {
      for (var column = 0; column < _grid; column++) {
        var opaque = 0;
        for (final (dx, dy) in const [
          (.5, .5), (.2, .2), (.8, .2), (.2, .8), (.8, .8), //
        ]) {
          final x = ((column + dx) / _grid * width).floor();
          final y = ((row + dy) / _grid * height).floor();
          if (pixels.getUint8((y * width + x) * 4 + 3) > 127) opaque++;
        }
        final animal = opaque >= 3;
        _cells[row * _grid + column] = animal ? 1 : 0;
        if (animal) _all++;
      }
    }
    _open = 0;
    notifyListeners();
  }

  /// The brush moves from [from] to [to]; both are the same for a dot.
  void paint(Offset from, Offset to) {
    _pieces.add((from, to));
    _uncover(from, to);
    if (_pieces.length >= _mostPieces) _bake();
    notifyListeners();
  }

  /// The finger is up: its line goes into [uncovered].
  void lift() {
    if (_pieces.isEmpty) return;
    _bake();
    notifyListeners();
  }

  /// Covers the animal again.
  void restart() {
    _mask?.dispose();
    _uncovered?.dispose();
    _mask = _uncovered = null;
    _pieces.clear();
    for (var i = 0; i < _cells.length; i++) {
      if (_cells[i] == 2) _cells[i] = 1;
    }
    _open = 0;
    notifyListeners();
  }

  void _uncover(Offset from, Offset to) {
    const reach = brush / 2;
    int cell(double place) => (place * _grid).floor().clamp(0, _grid - 1);
    final way = to - from, long = way.distanceSquared;
    for (var row = cell(min(from.dy, to.dy) - reach);
        row <= cell(max(from.dy, to.dy) + reach);
        row++) {
      for (var column = cell(min(from.dx, to.dx) - reach);
          column <= cell(max(from.dx, to.dx) + reach);
          column++) {
        final at = row * _grid + column;
        if (_cells[at] != 1) continue;
        final middle =
            Offset((column + .5) / _grid, (row + .5) / _grid) - from;
        final along = long == 0
            ? 0.0
            : ((middle.dx * way.dx + middle.dy * way.dy) / long)
                .clamp(0.0, 1.0);
        if ((middle - way * along).distanceSquared > reach * reach) continue;
        _cells[at] = 2;
        _open++;
      }
    }
  }

  /// The mask is kept beside the result: lines that were laid over each other
  /// with the picture itself would harden its soft edges.
  void _bake() {
    final mask = _drawn((canvas) {
      if (_mask case final mask?) canvas.drawImage(mask, Offset.zero, Paint());
      canvas.scale(side.toDouble());
      drawPieces(canvas, _pieces, Paint());
    });
    _mask?.dispose();
    _mask = mask;
    _pieces.clear();
    final picture = _picture;
    if (picture == null) return;
    final uncovered = _drawn((canvas) {
      final room = Offset.zero & Size.square(side.toDouble());
      canvas
        ..drawImage(mask, Offset.zero, Paint())
        ..drawImageRect(picture, wholeOf(picture), room,
            Paint()..blendMode = BlendMode.srcIn);
    });
    _uncovered?.dispose();
    _uncovered = uncovered;
  }

  static ui.Image _drawn(void Function(Canvas canvas) draw) {
    final recorder = ui.PictureRecorder();
    draw(Canvas(recorder));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(side, side);
    picture.dispose();
    return image;
  }

  static Rect wholeOf(ui.Image picture) =>
      Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble());

  /// Draws lines with [paint] on a canvas on which the picture is 1 wide and
  /// high.
  static void drawPieces(
      Canvas canvas, List<(Offset, Offset)> pieces, Paint paint) {
    paint
      ..strokeWidth = brush
      ..strokeCap = StrokeCap.round;
    for (final (from, to) in pieces) {
      from == to
          ? canvas.drawCircle(from, brush / 2, paint)
          : canvas.drawLine(from, to, paint);
    }
  }
}
