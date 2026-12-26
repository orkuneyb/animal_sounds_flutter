import 'dart:math';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../nature/paw.dart';
import '../nature/plank.dart';
import '../nature/tones.dart';
import '../nature/touch.dart';
import '../stage/stage_picture.dart';
import '../widgets/pressable.dart';
import 'home_model.dart';
import 'home_painters.dart';

/// An animal at its place in a home, with a board in front of it: its name
/// once it was found, a paw print before.
class Resident extends StatelessWidget {
  const Resident({
    super.key,
    required this.animal,
    required this.found,
    required this.model,
    required this.pictures,
    required this.near,
    required this.onTap,
  });

  final Animal animal;
  final bool found;
  final HomeModel model;
  final HeldPictures pictures;

  /// See [Spot.near].
  final double near;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = animal.name.tr();
    return Padding(
      // Two animals next to each other are not one place to tap.
      padding: const EdgeInsets.all(Touch.gap / 2),
      child: Pressable(
      onTap: onTap,
      semanticLabel: name,
      child: LayoutBuilder(
        builder: (context, room) {
          final board = (room.maxHeight * .19).clamp(24.0, 50.0);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                bottom: board * .72,
                child: CustomPaint(
                  painter: ResidentPainter(
                    animal: animal,
                    model: model,
                    pictures: pictures,
                    near: near,
                  ),
                ),
              ),
              Positioned(
                left: 4,
                right: 4,
                bottom: 0,
                height: board,
                child: Center(
                  child: Stirs(
                    child: RepaintBoundary(
                        child: _buildBoard(name, board - 9)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      ),
    );
  }

  Widget _buildBoard(String name, double height) => Plank(
        seed: animal.index + 11,
        nails: false,
        rim: true,
        padding: EdgeInsets.symmetric(
            horizontal: height * .52, vertical: height * .10),
        child: found
            ? FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(name, style: carvedText(height * .60)),
              )
            : SizedBox(
                width: height * 1.1,
                child: Center(
                  child: CustomPaint(
                    size: Size.square(height * .56),
                    painter: const PawPainter(Color(0xCCFFF3D6)),
                  ),
                ),
              ),
      );
}

/// The walk as a row of paw prints, one for every stop. They point the way
/// the language is read.
class WalkPrints extends StatelessWidget {
  const WalkPrints({
    super.key,
    required this.stops,
    required this.current,
    required this.height,
  });

  final int stops, current;
  final double height;

  @override
  Widget build(BuildContext context) {
    final turn = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    return Semantics(
      container: true,
      label: '${current + 1}/$stops',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < stops; i++)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: height * .25),
              child: Transform.rotate(
                angle: turn * pi / 2,
                child: CustomPaint(
                  size: Size.square(i == current ? height : height * .66),
                  painter: i == current
                      ? const PawPainter(Tones.bark)
                      : const PawPainter(Color(0xB3FFF3D6)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// How many animals of a home were found: a paw and two numbers.
class FoundCount extends StatelessWidget {
  const FoundCount({super.key, required this.found, required this.all});

  final int found, all;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, room) {
          final size = room.biggest.shortestSide;
          return Column(
            children: [
              CustomPaint(
                size: Size(size * .60, size * .55),
                painter: const PawPainter(Tones.paw, edge: Tones.pawDark),
              ),
              SizedBox(height: size * .05),
              SizedBox(
                height: size * .40,
                child: FittedBox(
                  child: Text(
                    '$found/$all',
                    // A dark rim, readable on every landscape. A blurred
                    // shadow would cost a weak phone more than the animals.
                    style: carvedText(size * .32).copyWith(shadows: const [
                      Shadow(color: Tones.bark, offset: Offset(1.2, 0)),
                      Shadow(color: Tones.bark, offset: Offset(-1.2, 0)),
                      Shadow(color: Tones.bark, offset: Offset(0, -1.2)),
                      Shadow(color: Tones.bark, offset: Offset(0, 1.8)),
                    ]),
                  ),
                ),
              ),
            ],
          );
        },
      );
}
