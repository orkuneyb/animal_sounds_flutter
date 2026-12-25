import 'package:flutter/material.dart';

import '../nature/log_button.dart';
import '../nature/paper.dart';
import '../nature/plank.dart';
import '../nature/tones.dart';
import 'pressable.dart';

/// The ring around the tool that is in use.
const _inUse = BorderSide(color: Tones.leafDark, width: 3.5);

/// A tool of the painting page on a slice of wood; an [active] one has a
/// green ring.
class PaintTool extends StatelessWidget {
  const PaintTool({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;

  static const double size = 46;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: ShapeDecoration(
              shape: CircleBorder(side: active ? _inUse : BorderSide.none)),
          child: LogButton(size: size, icon: icon, label: label, onTap: onTap),
        ),
      );
}

/// A brush, shown as the dab of [color] it leaves.
class BrushDot extends StatelessWidget {
  const BrushDot({
    super.key,
    required this.width,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final double width;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        child: Pressable(
          semanticLabel: label,
          onTap: onTap,
          child: Container(
            width: 48,
            height: 48,
            decoration: ShapeDecoration(
              color: SheetPainter.color,
              shape: CircleBorder(
                side: selected
                    ? _inUse
                    : const BorderSide(color: KraftPaper.pencil, width: 1.5),
              ),
            ),
            child: Center(
              child: Container(
                width: width + 4,
                height: width + 4,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  // White paint on white paper.
                  border: Border.all(color: KraftPaper.pencil, width: 1),
                ),
              ),
            ),
          ),
        ),
      );
}

/// A board with a dab of every colour. Where there is no room for all of
/// them it can be pushed along.
class PaintTray extends StatelessWidget {
  const PaintTray({
    super.key,
    required this.colors,
    required this.selected,
    required this.onSelected,
  });

  final List<Color> colors;
  final Color? selected;
  final ValueChanged<Color> onSelected;

  static const double height = 72;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: const PlankPainter(seed: 9, nails: false),
          child: Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  for (final (i, color) in colors.indexed)
                    _buildDab(color, '${i + 1} / ${colors.length}'),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _buildDab(Color color, String label) {
    final chosen = color == selected;
    return Semantics(
      selected: chosen,
      child: Pressable(
        semanticLabel: label,
        onTap: () => onSelected(color),
        child: SizedBox(
          width: 52,
          height: 56,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: chosen ? 48 : 40,
              height: chosen ? 48 : 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(
                    color: Tones.carved, width: chosen ? 4 : 2),
              ),
              child: chosen
                  ? Icon(
                      Icons.check_rounded,
                      size: 24,
                      color: color.computeLuminance() > .5
                          ? Tones.bark
                          : Colors.white,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
