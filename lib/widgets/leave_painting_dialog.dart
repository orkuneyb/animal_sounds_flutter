import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/utils/system_bars.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// Asks whether to leave a painting that is not saved.
///
/// Made for children who cannot read: two large pictures, a brush to go on
/// and the bin of the tool bar to leave the painting behind.
class LeavePaintingDialog extends StatelessWidget {
  const LeavePaintingDialog({super.key});

  /// True if the painting may be lost. Closing the question keeps it.
  static Future<bool> show(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (_) =>
            const SystemBars(onDark: true, child: LeavePaintingDialog()),
      ) ??
      false;

  @override
  Widget build(BuildContext context) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'leave_painting_title'.tr(),
                style: inkText(21),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _choice(
                    context,
                    leave: false,
                    icon: Icons.brush_rounded,
                    label: 'keep_painting',
                    color: Tones.leafDark,
                  ),
                  const SizedBox(width: 12),
                  _choice(
                    context,
                    leave: true,
                    icon: Icons.delete_outline_rounded,
                    label: 'leave_painting',
                    color: Tones.berryDark,
                  ),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _choice(
    BuildContext context, {
    required bool leave,
    required IconData icon,
    required String label,
    required Color color,
  }) =>
      Expanded(
        child: Pressable(
          key: ValueKey(label),
          semanticLabel: label.tr(),
          onTap: () => Navigator.pop(context, leave),
          child: Column(
            children: [
              CustomPaint(
                painter: const LogPainter(),
                child: SizedBox.square(
                  dimension: 92,
                  child: Icon(icon, size: 50, color: color),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                label.tr(),
                style: inkText(16),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
}
