import 'package:flutter/material.dart';

import '../nature/log_button.dart';
import '../nature/paw.dart';
import '../nature/plank.dart';
import '../nature/tones.dart';
import '../widgets/pressable.dart';

/// A thing that stands on the shelf below the map: a slice of wood with a
/// picture, and its word on the board.
class ShelfItem extends StatelessWidget {
  const ShelfItem({
    super.key,
    required this.icon,
    required this.color,
    required this.word,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String word;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        semanticLabel: word,
        child: LayoutBuilder(
          builder: (context, room) {
            final slice = room.maxHeight / 1.30;
            return Stack(
              alignment: Alignment.topCenter,
              children: [
                CustomPaint(
                  painter: const LogPainter(),
                  child: SizedBox.square(
                    dimension: slice,
                    child: Icon(icon, size: slice * .52, color: color),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: slice * .34,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(word, style: carvedText(slice * .25)),
                  ),
                ),
              ],
            );
          },
        ),
      );
}

/// The board the things stand on. It runs to the edges of the screen.
class ShelfBoard extends StatelessWidget {
  const ShelfBoard({super.key});

  @override
  Widget build(BuildContext context) => const IgnorePointer(
        child: OverflowBox(
          alignment: Alignment.center,
          child: CustomPaint(
            painter: PlankPainter(seed: 5, nails: false),
            size: Size.infinite,
          ),
        ),
      );
}

/// The name of a home on a board, and below it how many of its animals were
/// found. Long names shrink to the room there is.
class HomeSign extends StatelessWidget {
  const HomeSign({
    super.key,
    required this.name,
    required this.found,
    required this.all,
    required this.height,
  });

  final String name;
  final int found, all;

  /// Of both boards together.
  final double height;

  @override
  Widget build(BuildContext context) {
    final letters = height / 2.78, small = letters * .62;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Plank(
            seed: 3,
            padding: EdgeInsets.symmetric(
                horizontal: letters, vertical: letters * .25),
            child: Text(name, maxLines: 1, style: carvedText(letters)),
          ),
          Plank(
            seed: 5,
            nails: false,
            padding: EdgeInsets.symmetric(
                horizontal: small * .9, vertical: small * .22),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(
                  painter: const PawPainter(Color(0xFFF6B84A)),
                  size: Size.square(small * .95),
                ),
                SizedBox(width: small * .4),
                Text('$found/$all', style: carvedText(small)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
