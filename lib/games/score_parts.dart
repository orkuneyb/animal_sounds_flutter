import 'package:flutter/material.dart';

import '../nature/log_button.dart';
import '../nature/paper.dart';
import '../nature/tones.dart';

/// A number that counts something, burnt into a slice of a trunk.
class ScoreSlice extends StatelessWidget {
  const ScoreSlice(
    this.score, {
    super.key,
    required this.size,
    required this.label,
    this.icon = Icons.star_rounded,
  });

  final int score;
  final double size;

  /// Read by screen readers.
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        excludeSemantics: true,
        child: CustomPaint(
          painter: const LogPainter(),
          child: SizedBox.square(
            dimension: size,
            child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: size * .20, vertical: size * .13),
              child: FittedBox(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 20, color: Tones.pawDark),
                    Text('$score', style: inkText(22).copyWith(height: 1)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

/// Three stars, [earned] of them filled.
class Stars extends StatelessWidget {
  const Stars(this.earned, {super.key, this.size = 40});

  final int earned;
  final double size;

  static const Color _gold = Color(0xFFF6B92B);

  /// A dark rim, without which gold cannot be seen on light paper.
  static const _rim = [
    Shadow(color: Tones.plankDark, offset: Offset(1.4, 0)),
    Shadow(color: Tones.plankDark, offset: Offset(-1.4, 0)),
    Shadow(color: Tones.plankDark, offset: Offset(0, 1.8)),
    Shadow(color: Tones.plankDark, offset: Offset(0, -1.4)),
  ];

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: i < earned
                  ? Icon(Icons.star_rounded,
                      size: size, color: _gold, shadows: _rim)
                  : Icon(Icons.star_outline_rounded,
                      size: size, color: Tones.plankDark),
            ),
        ],
      );
}
