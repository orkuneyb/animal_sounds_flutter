import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../nature/home_look.dart';
import 'map_layout.dart';
import 'walk.dart';

/// The planet itself, its middle at the origin and the first home on top. It
/// never changes while it turns: one mesh with a colour in every corner, and
/// the prints of the walk, white as far as the animals of a home were found.
class PlanetGround {
  PlanetGround(MapLayout place, this._paw, List<double> found)
      : _mesh = _groundOf(place) {
    _printWalk(place, found);
  }

  /// Prints of one home.
  static const int _prints = 9;

  /// Corners of one home along a ring; more would not look rounder.
  static const int _steps = 20;

  final ui.Vertices _mesh;
  final ui.Image _paw;
  final Float32List _at = Float32List(_prints * 12 * 4);
  final Float32List _from = Float32List(_prints * 12 * 4);
  final Int32List _colors = Int32List(_prints * 12);

  void paint(Canvas canvas) {
    canvas
      ..drawVertices(_mesh, BlendMode.dst, Paint())
      ..drawRawAtlas(_paw, _at, _from, _colors, BlendMode.modulate, null,
          Paint()..filterQuality = FilterQuality.low);
  }

  /// The colour so many homes along the walk. A home keeps its own colour
  /// for two thirds of its length; then it runs into the next one.
  static Color _blend(double at, Color Function(HomeLook look) of) {
    final home = (at + .5).floor(), beyond = at - home;
    final here = of(HomeLook.of(walk[home % walk.length]));
    final further = beyond.abs() - .32;
    if (further <= 0) return here;
    final next = of(HomeLook.of(walk[(home + beyond.sign.round()) % walk.length]));
    return Color.lerp(here, next, further / .36)!;
  }

  static ui.Vertices _groundOf(MapLayout place) {
    final corners = walk.length * _steps;
    // Each ring from its outer edge to its inner one, as shares of the radius.
    final rings = <(double, double, Color Function(double at))>[
      (
        1,
        .988,
        (at) => Color.lerp(_blend(at, (l) => l.ground), Colors.white, .32)!
      ),
      (.988, .84, (at) => _blend(at, (l) => l.ground)),
      (.84, .60, (at) => _blend(at, (l) => l.shade)),
      // The earth below.
      (.60, .57, (_) => const Color(0xFF8A5526)),
      (.57, .10, (_) => const Color(0xFF9C6531)),
    ];
    final at = <Offset>[], colors = <Color>[], triangles = <int>[];
    for (final (outer, inner, colorAt) in rings) {
      final first = at.length;
      for (var i = 0; i <= corners; i++) {
        final home = i / _steps, color = colorAt(home);
        final angle = place.way * home * MapLayout.slice;
        final out = Offset(sin(angle), -cos(angle)) * place.radius;
        at
          ..add(out * outer)
          ..add(out * inner);
        colors
          ..add(color)
          ..add(color);
        if (i == corners) break;
        final here = first + i * 2;
        triangles.addAll([here, here + 1, here + 2, here + 1, here + 3, here + 2]);
      }
    }
    return ui.Vertices(VertexMode.triangles, at,
        colors: colors, indices: triangles);
  }

  void _printWalk(MapLayout place, List<double> found) {
    final size = place.radius * .034, scale = size / _paw.width;
    var i = 0;
    for (var home = 0; home < walk.length; home++) {
      final stamped = (_prints * found[home]).round();
      for (var print = 0; print < _prints; print++, i++) {
        final angle = place.way *
            (home + (print + .5) / _prints - .5) *
            MapLayout.slice;
        final far = place.radius * (print.isEven ? .885 : .915);
        final transform = RSTransform.fromComponents(
          // The toes point the way the walk goes.
          rotation: angle + place.way * pi / 2,
          scale: scale,
          anchorX: _paw.width / 2,
          anchorY: _paw.height / 2,
          translateX: sin(angle) * far,
          translateY: -cos(angle) * far,
        );
        _at
          ..[i * 4] = transform.scos
          ..[i * 4 + 1] = transform.ssin
          ..[i * 4 + 2] = transform.tx
          ..[i * 4 + 3] = transform.ty;
        _from
          ..[i * 4 + 2] = _paw.width.toDouble()
          ..[i * 4 + 3] = _paw.height.toDouble();
        _colors[i] = print < stamped ? 0xE6FFFFFF : 0x3D30200A;
      }
    }
  }
}
