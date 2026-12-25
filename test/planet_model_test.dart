import 'dart:math';

import 'package:animal_sounds_flutter/map/map_layout.dart';
import 'package:animal_sounds_flutter/map/planet_model.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screen_sizes.dart';

/// The planet under a finger, and which home a point on the screen belongs to.
void main() {
  late PlanetModel planet;
  setUp(() => planet = PlanetModel());

  /// Lets it turn until it lies still.
  void settle() {
    for (var i = 0; i < 600 && planet.turning; i++) {
      planet.tick(1 / 60);
    }
    expect(planet.turning, isFalse);
  }

  test('it lies still with the house on top', () {
    expect(planet.home, walk.first);
    planet.tick(1);
    expect(planet.turn, 0);
  });

  test('it follows the finger and then rests on the nearest home', () {
    planet.drag(1.3);
    expect(planet.turn, 1.3);
    expect(planet.home, walk[1]);
    planet.letGo(0);
    settle();
    expect(planet.turn, 1);
  });

  test('a throw goes on, but never past what a child can follow', () {
    planet.drag(.4);
    planet.letGo(6);
    settle();
    expect(planet.turn, 1);
    planet.letGo(-1000);
    settle();
    expect(planet.turn, -2);
    expect(planet.home, walk[walk.length - 2]);
  });

  test('a finger on the turning planet holds it', () {
    planet.turnTo(3);
    planet.tick(1 / 60);
    planet.drag(0);
    final held = planet.turn;
    planet.tick(1 / 60);
    expect(planet.turn, held);
  });

  test('it tells which home is on top when that changes, and only then', () {
    final tops = <int>[];
    planet.top.addListener(() => tops.add(planet.top.value));
    planet.turnTo(3);
    settle();
    expect(tops, [1, 2, 3]);
  });

  test('with reduced motion it jumps and nothing else moves', () {
    planet
      ..calm = true
      ..turnTo(5);
    expect(planet.turn, 5);
    planet.drag(.4);
    planet.letGo(3);
    expect(planet.turn, planet.turn.roundToDouble());
    var painted = 0;
    planet.addListener(() => painted++);
    planet.tick(1);
    expect(painted, 0);
    expect(planet.time, 0);
  });

  test('reduced motion in the middle of a turn ends it', () {
    planet
      ..turnTo(4)
      ..tick(1 / 60)
      ..calm = true;
    expect(planet.turn, 4);
  });

  test('a long pause does not throw the clock ahead', () {
    planet.tick(3600);
    expect(planet.time, lessThan(.1));
  });

  group('a point on the screen', () {
    /// The middle of the ground of the home [away] from the top.
    Offset ground(MapLayout place, double away) {
      final angle = place.way * away * MapLayout.slice;
      return place.centre +
          Offset(sin(angle), -cos(angle)) * place.radius * .95;
    }

    for (final direction in TextDirection.values) {
      test('belongs to the home drawn there, ${direction.name}', () {
        for (final (size, padding) in screenSizes) {
          final place = MapLayout(size, padding, direction, banner: true);
          for (final turned in [0, 7, -5, 12 * 40 + 3, -12 * 40 - 3]) {
            final planet = PlanetModel(start: turned.toDouble());
            for (final away in [-1, 0, 1]) {
              final point = ground(place, away.toDouble());
              final there = planet.placeAt(point, place);
              expect(there, turned + away, reason: '$size $turned $away');
              planet.turnTo(there!);
              for (var i = 0; i < 600 && planet.turning; i++) {
                planet.tick(1 / 60);
              }
              expect(planet.top.value, there);
              expect(planet.home, walk[there % walk.length]);
              planet
                ..turnTo(turned)
                ..calm = true
                ..calm = false;
            }
          }
        }
      });
    }

    test('in the sky belongs to none, the drawings do', () {
      for (final (size, padding) in screenSizes) {
        final place =
            MapLayout(size, padding, TextDirection.ltr, banner: true);
        final top = place.horizon;
        expect(planet.placeAt(Offset(size.width / 2, top - 30), place), 0);
        expect(
            planet.placeAt(Offset(size.width / 2, top - size.height), place),
            isNull);
      }
    });

    test('near the banner belongs to none', () {
      for (final (size, padding) in screenSizes) {
        final place =
            MapLayout(size, padding, TextDirection.ltr, banner: true);
        final near = place.banner!.inflate(15.9);
        for (var x = near.left; x <= near.right; x += 7) {
          for (var y = near.top; y <= near.bottom; y += 7) {
            expect(planet.placeAt(Offset(x, y), place), isNull,
                reason: '$size at $x, $y');
          }
        }
      }
    });
  });
}
