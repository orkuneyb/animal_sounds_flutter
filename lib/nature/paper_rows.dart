import 'package:flutter/material.dart';

import '../widgets/whole_words.dart';
import 'paper.dart';
import 'tones.dart';

/// The words above a sheet, written on the kraft paper itself.
class PaperHeading extends StatelessWidget {
  const PaperHeading(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(6, 0, 6, 8),
        child: Semantics(
            header: true, child: Text(words, style: inkText(19))),
      );
}

/// A sheet with rows below each other: the calm pages for the parents.
class PaperRows extends StatelessWidget {
  const PaperRows({super.key, required this.children, this.seed = 9});

  final List<Widget> children;
  final int seed;

  @override
  Widget build(BuildContext context) => PaperSheet(
        seed: seed,
        padding: const EdgeInsets.fromLTRB(8, 20, 8, 12),
        // So that the rows can show that they are touched.
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              for (final (i, child) in children.indexed) ...[
                if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
                child,
              ],
            ],
          ),
        ),
      );
}

/// One row: a sign, a few words and, if it leads somewhere, an arrow.
class PaperRow extends StatelessWidget {
  const PaperRow(
    this.icon, {
    super.key,
    required this.title,
    this.text,
    this.color = Tones.bark,
    this.words = Tones.bark,
    this.end,
    this.onTap,
  });

  final IconData icon;

  /// The colours of the sign and of the title.
  final Color color, words;
  final String title;
  final String? text;

  /// Stands at the end in place of the arrow.
  final Widget? end;
  final VoidCallback? onTap;

  /// For a row that cannot be used now. It can still be read.
  static const Color resting = Color(0xFF8A5E30);

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, size: 28, color: color),
        title: WholeWords(title, style: inkText(17, color: words)),
        subtitle: text == null
            ? null
            : WholeWords(text!,
                style: readText(14,
                    color: words == resting ? resting : KraftPaper.ink)),
        trailing: end ??
            (onTap == null
                ? null
                : const Icon(Icons.chevron_right_rounded,
                    color: KraftPaper.ink)),
        onTap: onTap,
      );
}

/// A row with a switch. Only the switch itself is for a finger: its words are
/// read, and may be touched by a child, without asking for a permission.
class PaperSwitch extends StatelessWidget {
  const PaperSwitch(
    this.icon, {
    super.key,
    required this.color,
    required this.title,
    required this.text,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color color;
  final String title, text;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: ListTile(
          leading: Icon(icon, size: 28, color: color),
          title: WholeWords(title, style: inkText(17)),
          subtitle: WholeWords(text, style: readText(14)),
          trailing: Switch(value: value, onChanged: onChanged),
        ),
      );
}
