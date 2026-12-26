import 'dart:math';

import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../nature/plank.dart';
import '../nature/tones.dart';
import '../repositories/animal_repository.dart';
import '../stage/stage_facts.dart';
import '../widgets/animal_picture.dart';
import '../widgets/pressable.dart';

/// What the picture on a [GameBoard] shows.
enum GameKind {
  /// An animal that thinks about a question.
  quiz(Color(0xFF9BD3E8), ['owl']),

  /// Somebody calls, but who is it?
  soundGuess(Color(0xFFF6CF6B), ['lion']),

  /// A big one and a small one.
  compare(Color(0xFFB5DB7C), ['elephant', 'mouse']),

  /// Half of it is painted.
  coloring(Color(0xFFF3B7A0), ['parrot']);

  const GameKind(this.ground, this._names);

  final Color ground;
  final List<String> _names;

  List<Animal> get animals => [
        for (final name in _names)
          AnimalRepository.animals.firstWhere((animal) => animal.name == name),
      ];
}

/// A game on the list: a picture that says without words what is played, in
/// a wooden frame with the name below.
class GameBoard extends StatelessWidget {
  const GameBoard({
    super.key,
    required this.kind,
    required this.title,
    required this.explanation,
    required this.onTap,
    this.chosen,
  });

  final GameKind kind;
  final String title;

  /// One sentence for screen readers.
  final String explanation;
  final VoidCallback onTap;

  /// Where one of several is chosen: whether it is this one. Null elsewhere.
  final bool? chosen;

  @override
  Widget build(BuildContext context) => chosen == null
      ? _buildBoard()
      : MergeSemantics(
          child: Semantics(selected: chosen, child: _buildBoard()));

  Widget _buildBoard() => Pressable(
        semanticLabel: '$title. $explanation',
        onTap: onTap,
        child: RepaintBoundary(
          child: LayoutBuilder(
            builder: (context, room) {
              final sign = (room.maxHeight * .26).clamp(34.0, 72.0);
              return Stack(
                children: [
                  Positioned.fill(
                    bottom: sign * .5,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: chosen == true ? Tones.paw : Tones.plankDark,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [
                          BoxShadow(color: Tones.shadow, offset: Offset(0, 5)),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(7),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: ColoredBox(
                            color: kind.ground,
                            child: Padding(
                              padding: EdgeInsets.only(bottom: sign * .42),
                              child: GamePicture(kind),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (chosen == true)
                    const PositionedDirectional(
                      top: 2,
                      end: 2,
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor: Tones.leafDark,
                        foregroundColor: Tones.carved,
                        child: Icon(Icons.check_rounded, size: 22),
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: sign,
                    child: Plank(
                      seed: kind.index + 11,
                      nails: false,
                      padding: EdgeInsets.symmetric(
                          horizontal: sign * .30, vertical: sign * .12),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(title,
                              maxLines: 1, style: carvedText(sign * .52)),
                        ),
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

/// What a game is about, drawn from pictures of animals and one sign.
class GamePicture extends StatelessWidget {
  const GamePicture(this.kind, {super.key});

  final GameKind kind;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, room) {
          final size = room.biggest;
          final [first, ...others] = kind.animals;
          return Stack(
            children: switch (kind) {
              GameKind.quiz => [
                  _Figure(first, size, x: .36, tall: .84),
                  _Sign(Icons.question_mark_rounded, size,
                      x: .76, y: .34, high: .46, color: Tones.berry),
                ],
              GameKind.soundGuess => [
                  _Figure(first, size,
                      x: .38, tall: .84, paint: const Color(0xFF5A3A1C)),
                  _Sign(Icons.volume_up_rounded, size,
                      x: .79, y: .36, high: .44, color: Tones.pawDark),
                ],
              GameKind.compare => [
                  _Figure(first, size, x: .36, tall: .92),
                  _Figure(others.first, size, x: .82, tall: .34),
                ],
              GameKind.coloring => [
                  _Figure(first, size, x: .40, tall: .88, half: true),
                  _Sign(Icons.brush_rounded, size,
                      x: .80, y: .52, high: .46, color: Tones.leafDark),
                ],
            },
          );
        },
      );
}

/// A sign as large as [high] of the picture, its middle at [x] and [y].
class _Sign extends StatelessWidget {
  const _Sign(this.icon, this.size,
      {required this.x,
      required this.y,
      required this.high,
      required this.color});

  final IconData icon;
  final Size size;
  final double x, y, high;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final side = min(size.height * high, size.width * .36);
    return Positioned(
      left: size.width * x - side / 2,
      top: size.height * y - side / 2,
      child: Icon(icon, size: side, color: color),
    );
  }
}

/// An animal that stands on the lower edge, [tall] of the picture high.
class _Figure extends StatelessWidget {
  const _Figure(this.animal, this.size,
      {required this.x, required this.tall, this.paint, this.half = false});

  final Animal animal;
  final Size size;
  final double x, tall;

  /// Only its shape, in this colour.
  final Color? paint;

  /// One half without colours.
  final bool half;

  /// Takes the colours out and leaves a pale drawing.
  static const _pale = ColorFilter.matrix([
    .15, .30, .06, 0, 122, //
    .15, .30, .06, 0, 122, //
    .15, .30, .06, 0, 122, //
    0, 0, 0, 1, 0, //
  ]);

  @override
  Widget build(BuildContext context) {
    final box = boxOf(animal);
    final side = min(size.height * tall / box.height,
        size.width * .66 / box.width);
    final picture = AnimalPicture(animal.imagePath, shownWidth: side);
    return Positioned(
      left: size.width * x - side * box.middle,
      top: size.height * .97 - side * box.bottom,
      width: side,
      height: side,
      child: switch (paint) {
        final color? => ColorFiltered(
            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
            child: picture,
          ),
        null when half => Stack(
            fit: StackFit.expand,
            children: [
              ColorFiltered(colorFilter: _pale, child: picture),
              ClipRect(clipper: _Half(box.middle), child: picture),
            ],
          ),
        null => picture,
      },
    );
  }
}

class _Half extends CustomClipper<Rect> {
  const _Half(this.until);

  final double until;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * until, size.height);

  @override
  bool shouldReclip(_Half old) => old.until != until;
}
