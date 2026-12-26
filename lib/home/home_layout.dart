import 'dart:math';

import 'package:flutter/widgets.dart';

/// Where one animal of a stop stands.
@immutable
class Spot {
  const Spot(this.room, this.near);

  /// Its drawing and its name, and all of it can be tapped.
  final Rect room;

  /// How large it is drawn: 1 in front, less further back.
  final double near;
}

/// Where everything in a home has its place: the sign on top, the animals on
/// the ground below it, the paw prints of the walk and the banner at the end.
class HomeLayout {
  /// For a screen of this [size], whose system bars cover the [padding].
  HomeLayout(
    this.size,
    EdgeInsets padding,
    TextDirection direction, {
    required bool banner,
  })  : _mirrored = direction == TextDirection.rtl,
        _safe = padding.deflateRect(Offset.zero & size) {
    final button = _grown(64, 64, 92), edge = _grown(12, 10, 24);
    final gap = _grown(8, 6, 16), print = _grown(26, 20, 40);

    final top = _safe.top + 8;
    final left = Rect.fromLTWH(_safe.left + edge, top, button, button);
    final right =
        Rect.fromLTWH(_safe.right - edge - button, top, button, button);
    back = _mirrored ? right : left;
    count = _mirrored ? left : right;
    sign = Rect.fromLTRB(
        left.right + gap, top, right.left - gap, top + button);

    this.banner = banner
        ? Rect.fromLTWH(
            _safe.center.dx - _banner.width / 2,
            _safe.bottom - _banner.height,
            _banner.width,
            _banner.height,
          )
        : null;
    // The prints keep the animals away from the banner.
    final row = max(print, banner ? clearance - 4 : 0.0);
    final below = (this.banner?.top ?? _safe.bottom) - 4;
    dots = Rect.fromLTRB(_safe.left, below - row, _safe.right, below);
    ground = Rect.fromLTRB(0, sign.bottom + gap, size.width, dots.top - 4);
  }

  /// The least distance between the banner and anything to tap.
  static const double clearance = 16;
  static const Size _banner = Size(320, 50);

  /// How much further down than the row the animals of a stop stand, as a
  /// share of it: nobody stands in a straight line.
  static const List<double> _jogs = [.08, 0, .01, .08, .07, 0];
  static const double _mostJog = .08;

  final Size size;
  final bool _mirrored;
  final Rect _safe;

  /// The button back to the map, the name of the home, and how many of its
  /// animals were found.
  late final Rect back, sign, count;

  /// One print for every stop.
  late final Rect dots;
  late final Rect? banner;

  /// Where the stops pass by, from edge to edge of the screen.
  late final Rect ground;

  /// [usual] on a phone of 360 x 640, more on a bigger screen.
  double _grown(double usual, double least, double most) {
    final side = size.height >= 480
        ? min(size.width, size.height * 360 / 640)
        : size.height;
    return (usual * side / 360).clamp(least, most);
  }

  /// The places of so many [animals], those further back first.
  List<Spot> spots(int animals) {
    final room = Rect.fromLTRB(
        _safe.left + 8, ground.top, _safe.right - 8, ground.bottom);
    final columns = _columns(animals, room.size);
    final rows = (animals / columns).ceil();
    final cell = Size(room.width / columns, room.height / rows);

    Spot spot(int i) {
      final row = i ~/ columns, column = i % columns;
      final inRow = min(columns, animals - row * columns);
      final place = _mirrored ? inRow - 1 - column : column;
      return Spot(
        Rect.fromLTWH(
          room.left + cell.width * ((columns - inRow) / 2 + place),
          room.top + cell.height * (row + _jogs[i % _jogs.length]),
          cell.width,
          cell.height * (1 - _mostJog),
        ),
        rows == 1 ? 1 : .84 + .16 * row / (rows - 1),
      );
    }

    return [for (var i = 0; i < animals; i++) spot(i)];
  }

  /// The fewest that leave the animals about as large as they can be: a wide
  /// place has room for a long name.
  static int _columns(int animals, Size room) {
    double tall(int columns) {
      final rows = (animals / columns).ceil();
      return min(room.width / columns * .92, room.height / rows * .78);
    }

    final counts = [for (var i = 1; i <= animals; i++) i];
    final best = counts.map(tall).reduce(max);
    return counts.firstWhere((columns) => tall(columns) >= best * .82);
  }

  /// How a landscape of this [picture] width moves behind so many [stops] on
  /// a screen of this [width]: how much of it is off the screen at the first
  /// stop, and how far it goes to the next. The animals stand still on it if
  /// it is wide enough for that.
  static (double, double) slide({
    required double width,
    required double picture,
    required int stops,
  }) {
    final spare = picture - width;
    final step = stops == 1 ? 0.0 : min(width, spare / (stops - 1));
    return ((spare - step * (stops - 1)) / 2, step);
  }
}
