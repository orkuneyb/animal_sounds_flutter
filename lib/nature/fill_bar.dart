import 'package:flutter/material.dart';

import 'tones.dart';

/// How far something is, from 0 to 1: a groove that fills with green from
/// where reading starts.
class FillBar extends StatelessWidget {
  const FillBar(this.value, {super.key, this.height = 10});

  final double value;
  final double height;

  static const Color groove = Color(0xFFE5D3AC);

  /// The part that is filled.
  static const Key filled = ValueKey('filled');

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: Container(
          height: height,
          width: double.infinity,
          color: groove,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: value.isNaN ? 0 : value.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
            builder: (context, share, _) => FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: share,
              heightFactor: 1,
              child: const ColoredBox(key: filled, color: Tones.leafDark),
            ),
          ),
        ),
      );
}
