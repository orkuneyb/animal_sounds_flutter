import 'package:flutter/material.dart';

import 'tones.dart';

/// A short message at the lower edge of the page. A new one takes the place
/// of the one before.
void showNote(
  BuildContext context,
  String text, {
  IconData? icon,
  Duration duration = const Duration(seconds: 2),
}) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          content: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: Tones.carved, size: 24),
                const SizedBox(width: 10),
              ],
              Expanded(child: Text(text)),
            ],
          ),
        ),
      );
