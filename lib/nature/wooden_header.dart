import 'package:flutter/material.dart';

import 'log_button.dart';
import 'plank.dart';

/// The top of every page behind the map: the way back, the name of the page
/// on a board and, if there is one, a last thing at the end.
class WoodenHeader extends StatelessWidget {
  const WoodenHeader(this.title, {super.key, this.end, this.onBack});

  final String title;

  /// As wide as the button at most; the name stays in the middle.
  final Widget? end;

  /// Instead of just closing the page.
  final VoidCallback? onBack;

  /// The width of the button on a screen of this [size].
  static double buttonOn(Size size) =>
      (size.shortestSide * .145).clamp(48.0, 84.0);

  @override
  Widget build(BuildContext context) {
    final button = buttonOn(MediaQuery.sizeOf(context));
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: SizedBox(
        height: button,
        child: Row(
          children: [
            LogButton(
              size: button,
              icon: Icons.arrow_back_rounded,
              label: MaterialLocalizations.of(context).backButtonTooltip,
              onTap: onBack ?? () => Navigator.pop(context),
            ),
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
