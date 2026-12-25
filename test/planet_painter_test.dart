import 'dart:math';
import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/map/map_layout.dart';
import 'package:animal_sounds_flutter/map/planet_model.dart';
import 'package:animal_sounds_flutter/map/planet_painter.dart';
import 'package:animal_sounds_flutter/map/planet_pictures.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/nature/home_look.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screen_sizes.dart';

/// What the planet shows has to be what the finger and the sign mean.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const size = Size(360, 640);

  Future<ByteData> paint(PlanetModel planet, TextDirection direction,
      {double Function(int home)? found, Size size = size}) async {
    final pictures = PlanetPictures(), stamps = PlanetStamps(size, 1);
    final painter = PlanetPainter(
      model: planet,
      place: MapLayout(size, EdgeInsets.zero, direction, banner: true),
      pictures: pictures,
      stamps: stamps,
      found: [
        for (var i = 0; i < walk.length; i++) found?.call(i) ?? 0,
      ],
    );
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder), size);
    final image = await recorder
        .endRecording()
        .toImage(size.width.round(), size.height.round());
    final data = (await image.toByteData())!;
    stamps.dispose();
    pictures.dispose();
    return data;
  }

  Color at(ByteData data, Offset point) {
    final i = (point.dy.round() * size.width.round() + point.dx.round()) * 4;
    return Color.fromARGB(data.getUint8(i + 3), data.getUint8(i),
        data.getUint8(i + 1), data.getUint8(i + 2));
  }

  void expectNear(Color seen, Color wanted, String reason) {
    int far(double a, double b) => ((a - b) * 255).abs().round();
    expect(
      max(far(seen.r, wanted.r),
          max(far(seen.g, wanted.g), far(seen.b, wanted.b))),
      lessThan(4),
      reason: '$reason: $seen instead of $wanted',
    );
  }

  test('sky and ground leave no hole on any screen', () async {
    for (final (screen, _) in screenSizes) {
      final planet = PlanetModel(start: 2.4);
      final data = await paint(planet, TextDirection.ltr, size: screen);
      var holes = 0;
      for (var i = 3; i < data.lengthInBytes; i += 4) {
        if (data.getUint8(i) != 255) holes++;
      }
      expect(holes, 0, reason: '$screen');
      planet.dispose();
    }
  });

  for (final direction in TextDirection.values) {
    test('the ground has the colour of the home it belongs to, '
        '${direction.name}', () async {
      final place = MapLayout(size, EdgeInsets.zero, direction, banner: true);
      for (final turned in [for (var i = 0; i < 12; i++) i, -1, 41, -500]) {
        final planet = PlanetModel(start: turned.toDouble());
        final data = await paint(planet, direction);
        // Just below the horizon, where there are no prints yet.
        for (final away in const [-.72, 0, .72]) {
          final angle = place.way * away * MapLayout.slice;
          final point = place.centre +
              Offset(sin(angle), -cos(angle)) * place.radius * .96;
          final there = planet.placeAt(point, place)!;
          expect(there, turned + away.round());
          expectNear(at(data, point),
              HomeLook.of(PlanetModel.homeOf(there)).ground, 'place $there');
        }
        expectNear(at(data, Offset.zero),
            HomeLook.of(PlanetModel.homeOf(turned)).sky, 'sky at $turned');
      }
    });
  }

  test('as many prints are white as animals were found', () async {
    int white(ByteData data) {
      var count = 0;
      for (var i = 0; i < data.lengthInBytes; i += 4) {
        if (data.getUint8(i) > 235 &&
            data.getUint8(i + 1) > 225 &&
            data.getUint8(i + 2) > 215) {
          count++;
        }
      }
      return count;
    }

    // The jungle is dark: only clouds and prints are white.
    final planet = PlanetModel(start: 6);
    final none = white(await paint(planet, TextDirection.ltr));
    final half =
        white(await paint(planet, TextDirection.ltr, found: (_) => .5));
    final all = white(await paint(planet, TextDirection.ltr, found: (_) => 1));
    expect(half - none, greaterThan(200));
    expect(all - none, closeTo(2 * (half - none), (half - none) * .5));
  });

  testWidgets('it holds the pictures of the homes in view and no others',
      (tester) async {
    late BuildContext context;
    await tester.pumpWidget(Builder(builder: (c) {
      context = c;
      return const SizedBox();
    }));
    final pictures = PlanetPictures();
    addTearDown(pictures.dispose);
    final here = createLocalImageConfiguration(context);
    pictures.show(0, here);
    expect(pictures.held, hasLength(5 * 3));
    expect(pictures.held, contains('assets/lands/house.webp'));
    expect(pictures.held, contains('assets/lands/mountain.webp'));
    for (var place = 0; place < 40; place++) {
      pictures.show(place, here);
    }
    expect(pictures.held, hasLength(5 * 3));
    expect(pictures.held, contains('assets/animal_images/bear.webp'));
  });
}
