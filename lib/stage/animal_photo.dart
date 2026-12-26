import 'dart:math';

import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../nature/tones.dart';
import '../widgets/animal_picture.dart';
import 'scene.dart';
import 'stage_facts.dart';

/// A printed photo of an animal: a white rim, a little crooked. [below] is
/// written on the rim.
class PhotoPrint extends StatelessWidget {
  const PhotoPrint(Animal this.animal,
      {super.key, this.below = const [], this.fills = false})
      : blank = null;

  /// Not an animal in its landscape: [blank] stands in place of the photo.
  const PhotoPrint.blank(Widget this.blank,
      {super.key, this.below = const [], this.fills = false})
      : animal = null;

  final Animal? animal;
  final Widget? blank;
  final List<Widget> below;

  /// Takes all the height it is given instead of having one of its own.
  final bool fills;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: -.022,
        child: Container(
          padding: EdgeInsets.fromLTRB(10, 10, 10, below.isEmpty ? 10 : 8),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(color: Tones.shadow, offset: Offset(1, 4)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              fills
                  ? Expanded(
                      child: SizedBox.expand(
                          child: blank ?? AnimalPhoto(animal!)))
                  : AspectRatio(
                      aspectRatio: 1.32,
                      child: blank ?? AnimalPhoto(animal!)),
              if (below.isNotEmpty) const SizedBox(height: 6),
              ...below,
            ],
          ),
        ),
      );
}

/// The animal in the landscape it lives in.
class AnimalPhoto extends StatelessWidget {
  const AnimalPhoto(this.animal, {super.key, this.large = false});

  final Animal animal;

  /// For a very small photo: the animal is larger than the photo, and what is
  /// seen of it is its upper part.
  final bool large;

  /// Where its lower end is, as a share of the height of the photo, for an
  /// animal that takes [tall] of it. What an animal holds on to ends at the
  /// edge of the photo, not in the air.
  double _ground(double tall) => switch (moveOf(animal)) {
        StageMove.stands => .92,
        StageMove.perches => 1.03,
        StageMove.hangs => tall - .02,
        StageMove.drifts => .88,
        StageMove.floats => .5 + tall / 2,
      };

  @override
  Widget build(BuildContext context) {
    final scene = Scene.of(animal), box = boxOf(animal);
    return ColoredBox(
      color: scene.look.haze,
      child: LayoutBuilder(
        builder: (context, room) {
          final size = room.biggest;
          final tall = large
              ? max(size.height * 1.15, size.width / box.width * box.height)
              : min(size.height * .76,
                  size.width * .84 / box.width * box.height);
          final side = tall / box.height;
          final foot = Offset(
              size.width / 2,
              large
                  ? size.height * .10 + tall
                  : size.height * _ground(tall / size.height));
          return ClipRect(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    scene.picture,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, .5),
                    // The file is as large as a tablet.
                    cacheHeight:
                        (size.height * MediaQuery.devicePixelRatioOf(context))
                            .ceil(),
                    errorBuilder: (_, _, _) => const SizedBox(),
                  ),
                ),
                if (moveOf(animal) == StageMove.stands && !large)
                  Positioned(
                    left: foot.dx - side * box.width / 2,
                    top: foot.dy - tall * .05,
                    width: side * box.width,
                    height: tall * .10,
                    child: const DecoratedBox(
                      decoration: ShapeDecoration(
                          color: Tones.shadow, shape: OvalBorder()),
                    ),
                  ),
                Positioned(
                  left: foot.dx - side * box.middle,
                  top: foot.dy - side * box.bottom,
                  width: side,
                  height: side,
                  child: AnimalPicture(animal.imagePath, shownWidth: side),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
