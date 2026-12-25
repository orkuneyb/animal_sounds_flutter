import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../models/animal_traits.dart';
import '../nature/home_look.dart';
import '../nature/paw.dart';
import '../stage/stage_picture.dart';
import 'planet_model.dart';

/// The drawing of a home for the horizon, made by scripts/art/cutouts.py.
String landOf(AnimalHome home) => 'assets/lands/${home.name}.webp';

/// The pictures of the homes near the top of the planet. The others are let
/// go: all of them together would fill the memory of a small phone.
class PlanetPictures extends ChangeNotifier {
  /// So many homes to either side are held, one more than can be seen.
  static const int _around = 2;

  final Map<String, StagePicture> _pictures = {};

  Iterable<String> get held => _pictures.keys;

  ui.Image? operator [](String asset) => _pictures[asset]?.image;

  /// Holds what is needed while [place] is on top.
  void show(int place, ImageConfiguration configuration) {
    final wanted = <String>{
      for (var i = place - _around; i <= place + _around; i++)
        ...of(PlanetModel.homeOf(i)),
    };
    _pictures.removeWhere((asset, picture) {
      if (wanted.contains(asset)) return false;
      picture.dispose();
      return true;
    });
    for (final asset in wanted) {
      _pictures[asset] ??= StagePicture()
        ..addListener(notifyListeners)
        ..load(asset, configuration);
    }
  }

  static List<String> of(AnimalHome home) => [
        landOf(home),
        for (final guest in HomeLook.of(home).guests) Animal.pictureOf(guest),
      ];

  @override
  void dispose() {
    for (final picture in _pictures.values) {
      picture.dispose();
    }
    super.dispose();
  }
}

/// Small shapes that are drawn many times: made once as pictures, because a
/// picture is much cheaper to repeat than its outline.
class PlanetStamps {
  /// Sharp on a [screen] with this many [pixels] to a point.
  PlanetStamps(Size screen, double pixels)
      : paw = _stamp(Size.square(24 * pixels), (canvas, size) {
          canvas.drawPath(
            pawPath((Offset.zero & size).deflate(1)),
            Paint()..color = Colors.white,
          );
        }),
        shadow = _stamp(const Size(128, 28), (canvas, size) {
          canvas
            ..scale(1, size.height / size.width)
            ..drawCircle(
              Offset(size.width / 2, size.width / 2),
              size.width / 2,
              Paint()
                ..shader = ui.Gradient.radial(
                  Offset(size.width / 2, size.width / 2),
                  size.width / 2,
                  const [Color(0x6B281604), Color(0x4D281604), Color(0x00281604)],
                  const [0, .5, 1],
                ),
            );
        }),
        cloud = _stamp(
            Size(1, cloudHeight) * screen.shortestSide * .32 * pixels,
            (canvas, size) {
          canvas
            ..scale(size.width / 4.4)
            ..translate(2.2, 1.8)
            ..drawPath(_cloud, Paint()..color = const Color(0xCCFFFFFF));
        });

  static final Path _cloud = Path.combine(
    PathOperation.union,
    Path()
      ..addRRect(RRect.fromRectAndRadius(
          const Rect.fromLTRB(-2.1, -.6, 2.1, .6), const Radius.circular(.6))),
    Path.combine(
      PathOperation.union,
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(-.7, -.5), radius: .85)),
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(.5, -.7), radius: 1.1)),
    ),
  );

  /// Of the picture of a cloud, as a share of its width.
  static const double cloudHeight = 2.5 / 4.4;

  /// White, to be coloured.
  final ui.Image paw;
  final ui.Image shadow;
  final ui.Image cloud;

  static ui.Image _stamp(Size size, void Function(Canvas, Size) draw) {
    final recorder = ui.PictureRecorder();
    draw(Canvas(recorder), size);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(size.width.ceil(), size.height.ceil());
    picture.dispose();
    return image;
  }

  void dispose() {
    paw.dispose();
    shadow.dispose();
    cloud.dispose();
  }
}
