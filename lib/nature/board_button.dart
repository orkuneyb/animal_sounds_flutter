import 'package:flutter/material.dart';

import '../widgets/pressable.dart';
import 'plank.dart';
import 'tones.dart';
import 'touch.dart';

/// A large button with a word: a board, painted [Wood.green] when it is the
/// one that goes on. A long word shrinks to fit, or goes on in a second line
/// with [lines].
class BoardButton extends StatelessWidget {
  const BoardButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.leading,
    this.size = 22,
    this.wood = Wood.green,
    this.seed = 4,
    this.lines = 1,
    this.wide = true,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  /// In place of [icon].
  final Widget? leading;

  /// The height of the letters where there is room for them.
  final double size;
  final Wood wood;
  final int seed;
  final int lines;

  /// Takes all the width it can get, not only what the word needs.
  final bool wide;

  /// The board and its rim.
  static const EdgeInsets room = EdgeInsets.fromLTRB(
    PlankPainter.rimWidth,
    PlankPainter.rimWidth,
    PlankPainter.rimWidth,
    8,
  );

  @override
  Widget build(BuildContext context) {
    final sign =
        leading ??
        (icon == null
            ? null
            : Icon(icon, size: size * 1.25, color: Tones.carved));
    return Pressable(
      semanticLabel: label,
      onTap: onTap,
      child: Stirs(
        child: RepaintBoundary(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: Touch.least,
              minHeight: Touch.least,
            ),
            child: Padding(
              padding: room,
              child: Plank(
                rim: true,
                seed: seed,
                wood: wood,
                nails: false,
                padding: EdgeInsets.symmetric(
                  horizontal: size * .9,
                  vertical: size * .52,
                ),
                child: Row(
                  mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (sign != null) ...[sign, SizedBox(width: size * .4)],
                    Flexible(
                      child: lines > 1
                          ? Text(
                              label,
                              maxLines: lines,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: carvedText(size),
                            )
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                maxLines: 1,
                                style: carvedText(size),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
