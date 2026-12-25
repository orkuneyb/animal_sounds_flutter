import 'package:flutter/material.dart';

import 'paper.dart';
import 'tones.dart';

/// A sheet with a large sign and a few words: nothing here yet, or well done.
class NoticeSheet extends StatelessWidget {
  const NoticeSheet({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    this.color = Tones.pawDark,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) => PaperSheet(
        seed: 7,
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(icon, size: 72, color: color),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: inkText(20)),
            if (text != null) ...[
              const SizedBox(height: 6),
              Text(text!, textAlign: TextAlign.center, style: readText(16)),
            ],
          ],
        ),
      );
}

/// A page that has nothing to show yet: only [notice], in the middle.
class EmptyPage extends StatelessWidget {
  const EmptyPage(this.notice, {super.key});

  final NoticeSheet notice;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: notice,
          ),
        ),
      );
}
