import 'package:flutter/material.dart';

import '../widgets/pressable.dart';
import 'plank.dart';
import 'tones.dart';

/// A large button with a word: a board, painted [Wood.green] when it is the
/// one that goes on. A long word shrinks to fit.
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

  static const double _least = 48;

  @override
  Widget build(BuildContext context) {
    final sign = leading ??
        (icon == null
            ? null
            : Icon(icon, size: size * 1.25, color: Tones.carved));
    return Pressable(
      semanticLabel: label,
      onTap: onTap,
      child: RepaintBoundary(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minWidth: _least, minHeight: _least),
          child: Plank(
            seed: seed,
            wood: wood,
            nails: false,
            padding: EdgeInsets.symmetric(
                horizontal: size * .9, vertical: size * .52),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (sign != null) ...[sign, SizedBox(width: size * .4)],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label, maxLines: 1, style: carvedText(size)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
