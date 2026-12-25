import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../nature/home_look.dart';
import '../stage/stage_facts.dart';
import 'map_layout.dart';
import 'planet_ground.dart';
import 'planet_model.dart';
import 'planet_pictures.dart';
import 'walk.dart';

/// Paints the sky, the planet and the homes that stand on it. It runs once
/// per frame, so it only moves and repeats what was made before.
class PlanetPainter extends CustomPainter {
  PlanetPainter({
    required this.model,
    required this.place,
    required this.pictures,
    required this.stamps,
    required this.found,
  })  : _ground = PlanetGround(place, stamps.paw, found),
        super(repaint: Listenable.merge([model, pictures]));

  final PlanetModel model;
  final MapLayout place;
  final PlanetPictures pictures;
  final PlanetStamps stamps;

  /// How much of every home of the walk was found, from 0 to 1.
  final List<double> found;

  final PlanetGround _ground;

  final Paint _picture = Paint()..filterQuality = FilterQuality.medium;

  /// For what is drawn about as large as it is.
  final Paint _large = Paint()..filterQuality = FilterQuality.low;

  @override
  void paint(Canvas canvas, Size size) {
    _paintSky(canvas, size);
    canvas
      ..save()
      ..translate(place.centre.dx, place.centre.dy)
      ..rotate(-place.way * (model.turn % walk.length) * MapLayout.slice);
    _ground.paint(canvas);
    canvas.restore();

    final side = min(1.0, size.width * .5 / place.radius);
    // A home further round than this is out of view.
    final reach = asin(side) / MapLayout.slice + .55;
    for (var i = (model.turn - reach).ceil(); i <= model.turn + reach; i++) {
      _paintHome(canvas, i);
    }
  }

  void _paintSky(Canvas canvas, Size size) {
    final low = model.turn.floor(), mix = model.turn - low;
    final here = HomeLook.of(PlanetModel.homeOf(low));
    final next = HomeLook.of(PlanetModel.homeOf(low + 1));
    final sky = Color.lerp(here.sky, next.sky, mix)!;
    final haze = Color.lerp(here.haze, next.haze, mix)!;
    final horizon = place.horizon + 24;
    // Nothing is painted twice: below its edge the ground covers all.
    final half = size.width / 2, far = place.radius * place.radius;
    final end = half < place.radius
        ? place.centre.dy - sqrt(far - half * half) + 2
        : size.height;
    final bottom = max(end, horizon);
    canvas.drawVertices(
      ui.Vertices(
        VertexMode.triangleStrip,
        [
          Offset.zero,
          Offset(size.width, 0),
          Offset(0, horizon),
          Offset(size.width, horizon),
          Offset(0, bottom),
          Offset(size.width, bottom),
        ],
        colors: [sky, sky, haze, haze, haze, haze],
      ),
      BlendMode.dst,
      Paint(),
    );

    // Clouds drift at their own pace, slower than the ground.
    final whole = Offset.zero &
        Size(stamps.cloud.width.toDouble(), stamps.cloud.height.toDouble());
    for (var i = 0; i < 7; i++) {
      final angle = (i - 3) * .30 -
          place.way * (model.turn * MapLayout.slice * .45 % .30) +
          sin(model.time * .05 + i) * .02;
      final far = place.radius + size.height * (.30 + .09 * (i % 3));
      final middle =
          place.centre + Offset(sin(angle), -cos(angle)) * far;
      final wide = size.shortestSide * (.24 + .08 * (i % 2));
      final cloud = Rect.fromCenter(
          center: middle, width: wide, height: wide * PlanetStamps.cloudHeight);
      if (cloud.overlaps(Offset.zero & size)) {
        canvas.drawImageRect(stamps.cloud, whole, cloud, _large);
      }
    }
  }

  void _paintHome(Canvas canvas, int at) {
    final home = PlanetModel.homeOf(at), unit = place.unit;
    if (pictures[landOf(home)] case final land?) {
      final scale = min(unit * .84 / land.width, unit * .80 / land.height);
      _stand(canvas, at, -.10, unit * .05, () {
        canvas.drawImageRect(
          land,
          Offset.zero & Size(land.width.toDouble(), land.height.toDouble()),
          Rect.fromLTRB(-land.width * scale / 2, -land.height * scale,
              land.width * scale / 2, 0),
          _large,
        );
      });
    }
    final guests = HomeLook.of(home).guests;
    _paintGuest(canvas, at, guests[1], 1, -.30, .36, .085);
    _paintGuest(canvas, at, guests[0], 0, .22, .50, .10);
  }

  /// Turns the canvas so that [draw] stands upright on the horizon, [across]
  /// of a drawing away from the middle of the home [at], [deep] in the ground.
  void _stand(Canvas canvas, int at, double across, double deep,
      VoidCallback draw) {
    final aside = across * place.unit / place.arc;
    canvas
      ..save()
      ..translate(place.centre.dx, place.centre.dy)
      ..rotate(place.way * (at - model.turn + aside) * MapLayout.slice)
      ..translate(0, -place.radius + deep);
    draw();
    canvas.restore();
  }

  void _paintGuest(Canvas canvas, int at, String name, int which,
      double across, double high, double deep) {
    final image = pictures[Animal.pictureOf(name)];
    if (image == null) return;
    final box = stageBoxes[name]!, tall = place.unit * high;
    final wide = tall * box.width / box.height;
    final beat = (model.time * .5 + at * .37 + which * .55) % 2.6;
    final hop = beat < .45 ? sin(beat / .45 * pi) : 0.0;
    final breath = model.calm
        ? 0.0
        : sin(model.time * 2.2 + at + which) * .012 - hop * .03;
    _stand(canvas, at, across, place.unit * deep, () {
      final under = wide * (1 - hop * .15);
      canvas
        ..drawImageRect(
          stamps.shadow,
          Offset.zero &
              Size(stamps.shadow.width.toDouble(),
                  stamps.shadow.height.toDouble()),
          Rect.fromCenter(
              center: Offset.zero, width: under, height: under * .16),
          _picture,
        )
        ..drawImageRect(
          image,
          Rect.fromLTRB(
              box.left * image.width,
              box.top * image.height,
              box.right * image.width,
              box.bottom * image.height),
          Rect.fromLTRB(
              -wide / 2 * (1 - breath),
              -tall * (1 + breath) - hop * place.unit * .06,
              wide / 2 * (1 - breath),
              -hop * place.unit * .06),
          _picture,
        );
    });
  }

  @override
  bool shouldRepaint(PlanetPainter old) =>
      old.model != model || old.place != place || old.found != found;
}
