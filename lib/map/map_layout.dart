import 'dart:math';

import 'package:flutter/widgets.dart';

import '../nature/touch.dart';
import 'walk.dart';

/// Where everything on the map has its place. The planet fills the screen
/// from the horizon down; the homes stand on the horizon, and nothing to tap
/// comes near the banner.
class MapLayout {
  /// For a screen of this [size], whose system bars cover the [padding]. In a
  /// window that is too low there is no [banner], even if one is asked for.
  MapLayout(
    this.size,
    EdgeInsets padding,
    TextDirection direction, {
    required bool banner,
  }) : way = direction == TextDirection.rtl ? -1 : 1 {
    final safe = padding.deflateRect(Offset.zero & size);
    final below = _placeTop(safe, banner);
    _placeShelf(safe);
    _placePlanet(safe, below);
  }

  /// The angle of one home on the planet.
  static final double slice = 2 * pi / walk.length;

  /// The least distance between the banner and anything to tap.
  static const double clearance = 16;
  static const Size _banner = Size(320, 50);

  final Size size;

  /// 1 where the next home comes from the right, -1 where it comes from the
  /// left, the way the language is read.
  final int way;

  late final Rect search, settings;
  late final Rect? banner;

  /// Today and the album, each with its word below, at the ends of a board
  /// that begins at [shelfTop].
  late final List<Rect> shelf;
  late final double shelfTop;

  /// The middle of the planet, far below the screen.
  late final Offset centre;
  late final double radius;

  /// The room for the drawings of the home on top, down to the [horizon].
  late final Rect land;
  double get horizon => land.bottom;

  /// The most room the sign with the name and the count may take.
  late final Rect sign;

  /// The length of one home along the horizon.
  double get arc => radius * slice;

  /// What the drawings of a home are measured by: the length of a home, or
  /// less where the screen is too low for such a drawing.
  double get unit => min(arc, land.height / .84);

  bool get _upright => size.height >= 480;

  /// [usual] on a phone of 360 x 640, more on a bigger screen.
  double _grown(double usual, double least, double most) {
    final side =
        _upright ? min(size.width, size.height * 360 / 640) : size.height;
    return (usual * side / 360).clamp(least, most);
  }

  /// The corner buttons and the banner: between them where it fits, else
  /// below them. Returns where the free room begins.
  double _placeTop(Rect safe, bool withBanner) {
    final button = _grown(52, 48, 84), edge = _grown(12, 10, 24);
    final top = safe.top + 8;
    final left = Rect.fromLTWH(safe.left + edge, top, button, button);
    final right =
        Rect.fromLTWH(safe.right - edge - button, top, button, button);
    search = way > 0 ? left : right;
    settings = way > 0 ? right : left;

    final between = right.left - left.right >= _banner.width + 2 * clearance;
    if (!withBanner || safe.height < (between ? 240 : 380)) {
      banner = null;
      return left.bottom + 8;
    }
    final ad = banner = Rect.fromLTWH(
      safe.center.dx - _banner.width / 2,
      between
          ? max(top, left.center.dy - _banner.height / 2)
          : left.bottom + clearance,
      _banner.width,
      _banner.height,
    );
    return max(ad.bottom + clearance, left.bottom + 8);
  }

  void _placeShelf(Rect safe) {
    final item = _grown(66, 50, 96);
    final tall = item * 1.30, width = min(safe.width, 560.0) / 2;
    final top = safe.bottom - tall - 2;
    final items = [
      for (var i = 0; i < 2; i++)
        Rect.fromLTWH(
            safe.center.dx + (i - 1) * width + 6, top, width - 12, tall),
    ];
    shelf = way > 0 ? items : items.reversed.toList();
    shelfTop = top;
  }

  void _placePlanet(Rect safe, double top) {
    final room = shelfTop - Touch.gap - top;
    final widest = size.width * (size.shortestSide >= 600 ? .92 : 1.30);
    final board = min(_grown(94, 52, 190), max(44.0, room * .32));
    var gap = min(widest * .125, room * .13);
    // The least is for a window that is too low for all of this.
    final most = max(24.0, room - board - gap);
    // Homes much further apart than their drawings are high look lost.
    radius = min(widest, most * 1.25 / (.84 * slice));
    gap = min(gap, radius * .125);

    final spare = room - board - gap - min(most, arc * .84);
    final ground = top + min(most, arc * .84) + spare * .5;
    land = Rect.fromCenter(
      center: Offset(size.width / 2, (top + ground) / 2),
      width: arc * .84,
      height: ground - top,
    );
    centre = Offset(size.width / 2, ground + radius);
    sign = Rect.fromLTRB(
      safe.left + 12,
      ground + gap + spare * .2,
      safe.right - 12,
      ground + gap + spare * .2 + board,
    );
  }
}
