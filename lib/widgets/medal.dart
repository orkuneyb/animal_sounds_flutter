import 'package:flutter/material.dart';

import '../models/achievement.dart';
import '../nature/fill_bar.dart';
import '../nature/paper.dart';
import '../nature/tones.dart';

/// Gold once it is won, bare wood with a lock until then.
class Medal extends StatelessWidget {
  const Medal(this.badge, {super.key, this.size = 54, bool? won}) : _won = won;

  final Achievement badge;
  final double size;

  /// Whether it is won, if not as [badge] says.
  final bool? _won;

  @override
  Widget build(BuildContext context) {
    final won = _won ?? badge.isUnlocked;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Container(
            margin: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: won ? Tones.gold : FillBar.groove,
              border: Border.all(
                  color: won ? Tones.plankDark : KraftPaper.faint, width: 2.5),
            ),
            child: Center(
              child: Icon(badge.iconData,
                  size: size * .52, color: won ? Tones.bark : KraftPaper.pencil),
            ),
          ),
          if (!won)
            const PositionedDirectional(
              end: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                    color: Tones.plankDark, shape: BoxShape.circle),
                child: Padding(
                  padding: EdgeInsets.all(3),
                  child:
                      Icon(Icons.lock_rounded, size: 13, color: Tones.carved),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
