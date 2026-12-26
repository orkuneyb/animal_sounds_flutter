import 'dart:math';

import 'package:flutter/material.dart';

import 'log_button.dart';
import 'plank.dart';
import 'touch.dart';

/// The top of every page behind the map: the way back, the name of the page
/// on a board and, if there is one, a last thing at the end.
class WoodenHeader extends StatelessWidget {
  const WoodenHeader(this.title,
      {super.key, this.end, this.onBack, this.low = false, this.back = true});

  final String title;

  /// As wide as the button at most; the name stays in the middle.
  final Widget? end;

  /// False on a page there is no way back from.
  final bool back;

  /// Instead of just closing the page.
  final VoidCallback? onBack;

  /// No higher than [lowButton] allows, where the page needs all the room.
  final bool low;

  static const double lowButton = 64;

  /// The width of the button on a screen of this [size].
  static double buttonOn(Size size) =>
      (size.shortestSide * .145).clamp(Touch.least, 92.0);

  @override
  Widget build(BuildContext context) {
    final wanted = buttonOn(MediaQuery.sizeOf(context));
    final button = low ? min(wanted, lowButton) : wanted;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: SizedBox(
        height: button,
        child: Row(
          children: [
            if (back)
              LogButton(
                size: button,
                icon: Icons.arrow_back_rounded,
                label: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: onBack ?? () => Navigator.pop(context),
              )
            else
              SizedBox.square(dimension: button),
            const SizedBox(width: 8),
            Expanded(
              child: Center(
                child: Semantics(
                  header: true,
                  child: RepaintBoundary(
                    child: PlankSign(title, size: button * .52),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox.square(dimension: button, child: end),
          ],
        ),
      ),
    );
  }
}
