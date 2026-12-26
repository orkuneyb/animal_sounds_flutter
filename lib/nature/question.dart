import 'package:flutter/material.dart';

import '../utils/system_bars.dart';
import 'tones.dart';

/// Asks something on a sheet of paper. True only if [yes] was pressed.
///
/// With [danger], where [yes] loses something for good, the green button is
/// the one that keeps it. [mustAnswer] takes no tap next to the sheet.
Future<bool> askOnPaper(
  BuildContext context, {
  required String title,
  required String text,
  required String no,
  required String yes,
  bool danger = false,
  bool mustAnswer = false,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    barrierDismissible: !mustAnswer,
    builder: (window) {
      void close(bool answer) => Navigator.pop(window, answer);
      return SystemBars(
        onDark: true,
        child: AlertDialog(
        scrollable: true,
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 520),
        title: Text(title),
        content: Text(text),
        actions: danger
            ? [
                OutlinedButton(
                  onPressed: () => close(true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Tones.berryDark,
                    side: const BorderSide(color: Tones.berryDark, width: 2),
                  ),
                  child: Text(yes),
                ),
                FilledButton(
                    onPressed: () => close(false), child: Text(no)),
              ]
            : [
                TextButton(onPressed: () => close(false), child: Text(no)),
                FilledButton(
                    onPressed: () => close(true), child: Text(yes)),
              ],
        ),
      );
    },
  );
  return answer ?? false;
}
