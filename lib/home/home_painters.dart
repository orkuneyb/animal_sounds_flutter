import 'dart:math';

import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../stage/scene.dart';
import '../stage/stage_facts.dart';
import '../stage/stage_picture.dart';
import 'home_layout.dart';
import 'home_model.dart';

/// The landscape that glides past while a finger walks from stop to stop.
class LandscapePainter extends CustomPainter {
  LandscapePainter({
    required this.scenes,
    required this.pages,
    required this.pictures,
    required this.mirrored,
  }) : super(repaint: Listenable.merge([pages, pictures]));

  /// The landscape of every stop. Two neighbours that are not the same melt
  /// into each other.
  final List<Scene> scenes;
  final PageController pages;
  final HeldPictures pictures;

  /// The walk goes to the left, as the language is read.
  final bool mirrored;

  /// The lower part of the drawing fills the screen: the animals need more
  /// ground than the one on the stage.
  static const double _zoom = 1.30;

  double get _place => pages.hasClients && pages.position.haveDimensions
      ? pages.page!
      : pages.initialPage.toDouble();

  @override
  void paint(Canvas canvas, Size size) {
    final place = _place.clamp(0.0, scenes.length - 1.0);
    final here = place.floor(), rest = place - here;
    final scene = scenes[here];
    final next = scenes[min(here + 1, scenes.length - 1)];
    _paintScene(canvas, size, scene, place, 1);
    if (next != scene && rest > 0) {
      _paintScene(canvas, size, next, place, rest);
    }
  }

  void _paintScene(
      Canvas canvas, Size size, Scene scene, double place, double strength) {
    final picture = pictures[scene.picture];
    if (picture == null) return _paintColors(canvas, size, scene, strength);

    final scale = max(size.width / picture.width,
        size.height * _zoom / picture.height);
    final wide = picture.width * scale, tall = picture.height * scale;
    final first = scenes.indexOf(scene), last = scenes.lastIndexOf(scene);
    final (start, step) = HomeLayout.slide(
        width: size.width, picture: wide, stops: last - first + 1);
    final gone = start + step * (place.clamp(first, last) - first);
    final left = mirrored ? gone + size.width - wide : -gone;
    canvas.drawImageRect(
      picture,
      Rect.fromLTWH(-left / scale, (tall - size.height) / scale,
          size.width / scale, size.height / scale),
      Offset.zero & size,
      // It is shown larger than it is; a better filter would change nothing.
      Paint()
        ..filterQuality = FilterQuality.low
        ..color = Color.fromRGBO(0, 0, 0, strength),
    );
  }

  void _paintColors(Canvas canvas, Size size, Scene scene, double strength) {
    final look = scene.look;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, strength)
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [look.sky, look.haze, look.ground, look.shade],
          stops: const [0, .30, .32, 1],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(LandscapePainter old) =>
      old.pages != pages ||
      old.pictures != pictures ||
      old.mirrored != mirrored ||
      old.scenes != scenes;
}

/// How much of a hiding animal is seen from the top down, as a share of its
/// height: as far as its eyes. Most have them near the top.
const double _usualPeek = .37;
const Map<String, double> _peeks = {
  'butterfly': .58,
  'bee': .58,
  'cricket': .58,
  'ladybug': .60,
  'grasshopper': .46,
  'tarantula': .56,
  'bison': .48,
  'musk_ox': .50,
  'moose': .50,
  'reindeer': .54,
  'deer': .46,
  'ibex': .44,
  'wild_boar': .46,
  'skunk': .67,
  'coati': .56,
  'gibbon': .54,
  'hedgehog': .50,
  'rhinoceros_beetle': .50,
  'squirrel': .44,
  'fox': .44,
  'penguin': .44,
  'whale': .76,
  'clownfish': .54,
  'starfish': .54,
};

/// One animal of a home: in the open and breathing once it was found, before
/// that behind its hiding place with eyes and ears above it.
class ResidentPainter extends CustomPainter {
  ResidentPainter({
    required this.animal,
    required this.model,
    required this.pictures,
    required this.near,
  })  : _scene = Scene.of(animal),
        _box = boxOf(animal),
        _move = moveOf(animal),
        super(repaint: Listenable.merge([model, pictures]));

  final Animal animal;
  final HomeModel model;
  final HeldPictures pictures;

  /// See [Spot.near].
  final double near;

  final Scene _scene;
  final StageBox _box;
  final StageMove _move;

  /// A round shadow one pixel wide, to be pressed flat.
  static final Shader _shade = const RadialGradient(
    colors: [Color(0x6B281604), Color(0x4D281604), Color(0x00281604)],
    stops: [0, .5, 1],
  ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));

  /// No two animals of a stop move together.
  double get _own => animal.index * 1.7;

  @override
  void paint(Canvas canvas, Size size) {
    final foot = Offset(size.width / 2, size.height * .96);
    final tall = min(size.height * near * .92,
        size.width * near * .94 / _box.width * _box.height);
    final out = model.out(animal.index);
    if (out == 1) return _paintFound(canvas, foot, tall);
    if (out == 0) return _paintHidden(canvas, foot, tall, size.width);
    _paintJump(canvas, foot, tall, size.width, out);
  }

  void _paintFound(Canvas canvas, Offset foot, double tall) {
    final t = model.time + _own, wide = tall / _box.height * _box.width;
    // A little hop every now and then.
    final beat = t * .5 % 3.4, hop = beat < .5 ? sin(beat * 2 * pi) : 0.0;
    final breath = model.calm ? 0.0 : sin(t * 2.1) * .010;
    switch (_move) {
      case StageMove.stands:
        final lift = model.calm ? 0.0 : hop;
        _paintShadow(canvas, foot, wide * (1 - lift * .1), tall * .10);
        _paintAnimal(canvas, foot - Offset(0, lift * tall * .05), tall,
            squash: breath - lift * .03);
        // There is open water here: a wave or a floe carries it.
        if (_scene == Scene.shore || _scene == Scene.ice) {
          _paintHide(canvas, foot + Offset(0, tall * .03),
              Size(wide * 1.15, tall * .17));
        }
      case StageMove.perches:
        _paintShadow(canvas, foot, wide, tall * .10);
        _paintAnimal(canvas, foot, tall, squash: breath);
        // It holds on to a branch that ends in the air.
        _paintHide(canvas, foot, Size(wide * .95, tall * .30));
      case StageMove.hangs:
        _paintAnimal(canvas, foot, tall, squash: breath);
        _paintHide(canvas, foot, Size(wide * 1.1, tall * .45));
      case StageMove.drifts:
        _paintAnimal(canvas, foot - Offset(0, tall * (.02 + breath)), tall);
      case StageMove.floats:
        final lift = .10 + (model.calm ? 0 : sin(t * 1.6) * .035);
        _paintShadow(canvas, foot, wide * .6, tall * .07);
        _paintAnimal(canvas, foot - Offset(0, tall * lift), tall * .90);
    }
  }

  /// Up and down behind the hiding place, like peekaboo.
  void _paintHidden(Canvas canvas, Offset foot, double tall, double room) {
    final hide = _hideSize(tall, room), t = model.time + _own;
    final peek = model.calm ? 0.0 : sin(t * 1.1) * .05;
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(-room, -tall * 3, room * 2, foot.dy));
    _paintAnimal(canvas, foot + Offset(0, _sunk(hide, tall) - peek * tall),
        tall * .94);
    canvas.restore();
    _paintShadow(canvas, foot, hide.width, tall * .10);
    _paintHide(canvas, foot, hide,
        turn: model.calm || !_scene.hidesSway ? 0 : sin(t * 1.3) * .012);
  }

  /// Out over the hiding place, which sinks into the ground behind it.
  void _paintJump(
      Canvas canvas, Offset foot, double tall, double room, double out) {
    final hide = _hideSize(tall, room);
    final up = Curves.easeOut.transform(min(1, out * 2));
    final at = foot +
        Offset(0, _sunk(hide, tall) * (1 - up) - sin(out * pi) * tall * .22);
    final behind = out < .5;
    if (behind) _paintAnimal(canvas, at, tall * .94);
    _paintShadow(canvas, foot, hide.width, tall * .10);
    _paintHide(canvas, foot,
        Size(hide.width, hide.height * (1 - Curves.easeIn.transform(out))));
    if (!behind) _paintAnimal(canvas, at, tall * (.94 + .06 * out));
  }

  /// As wide as the animal is high and a half, in the shape of its drawing.
  Size _hideSize(double tall, double room) {
    final picture = pictures[_scene.hides];
    final wide = min(room * .98, tall * 1.55);
    final shape = picture == null ? 2.4 : picture.width / picture.height;
    return Size(wide, wide / shape);
  }

  /// How far down an animal is of which only the top is seen.
  double _sunk(Size hide, double tall) =>
      tall * (.94 - (_peeks[animal.name] ?? _usualPeek)) - hide.height * .76;

  void _paintAnimal(Canvas canvas, Offset foot, double tall,
      {double squash = 0}) {
    final image = pictures[animal.imagePath];
    if (image == null) return;
    // The whole picture is so large that the animal in it is this tall.
    final side = tall / _box.height;
    final wide = side * (1 + squash), high = side * (1 - squash);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(foot.dx - wide * _box.middle, foot.dy - high * _box.bottom,
          wide, high),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _paintHide(Canvas canvas, Offset foot, Size size, {double turn = 0}) {
    final image = pictures[_scene.hides];
    if (image == null) return;
    canvas
      ..save()
      ..translate(foot.dx, foot.dy + size.height * .04)
      ..rotate(turn)
      ..drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(-size.width / 2, -size.height, size.width, size.height),
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore();
  }

  void _paintShadow(Canvas canvas, Offset foot, double wide, double high) =>
      canvas
        ..save()
        ..translate(foot.dx, foot.dy)
        ..scale(wide / 2, high / 2)
        ..drawCircle(Offset.zero, 1, Paint()..shader = _shade)
        ..restore();

  @override
  bool shouldRepaint(ResidentPainter old) =>
      old.animal != animal ||
      old.model != model ||
      old.pictures != pictures ||
      old.near != near;
}
