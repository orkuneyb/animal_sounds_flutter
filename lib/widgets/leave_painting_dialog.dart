import 'package:animal_sounds_flutter/utils/colors/colors.dart';
import 'package:animal_sounds_flutter/utils/styles.dart';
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
        builder: (_) => const LeavePaintingDialog(),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'leave_painting_title'.tr(),
              style: AppTextStyles.headingSmall.copyWith(
                color: AppColors.onSurface,
              ),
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
                  color: AppColors.primary,
                  iconColor: AppColors.onPrimary,
                ),
                const SizedBox(width: 12),
                _choice(
                  context,
                  leave: true,
                  icon: Icons.delete_outline_rounded,
                  label: 'leave_painting',
                  color: AppColors.errorContainer,
                  iconColor: AppColors.error,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _choice(
    BuildContext context, {
    required bool leave,
    required IconData icon,
    required String label,
    required Color color,
    required Color iconColor,
  }) {
    return Expanded(
      child: InkWell(
        key: ValueKey(label),
        onTap: () => Navigator.of(context).pop(leave),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              child: Icon(icon, size: 48, color: iconColor),
            ),
            const SizedBox(height: 8),
            Text(
              label.tr(),
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
