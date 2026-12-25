import 'package:flutter/material.dart';

import '../widgets/page_banner.dart';
import 'paper.dart';
import 'wooden_header.dart';

/// The frame of a page on kraft paper: the wooden header, the page and, only
/// if it asks for one, the banner.
class PaperPage extends StatelessWidget {
  const PaperPage({
    super.key,
    required this.title,
    required this.child,
    this.end,
    this.onBack,
    this.banner = false,
    this.lowHeader = false,
  });

  final String title;

  /// See [WoodenHeader.end], [WoodenHeader.onBack] and [WoodenHeader.low].
  final Widget? end;
  final VoidCallback? onBack;
  final bool lowHeader;
  final bool banner;

  /// Gets all the room that is left.
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: KraftPaper(
          child: SafeArea(
            child: Column(
              children: [
                WoodenHeader(title, end: end, onBack: onBack, low: lowHeader),
                Expanded(child: child),
                if (banner) const PageBanner(),
              ],
            ),
          ),
        ),
      );
}

/// Sheets below each other that scroll, no wider than can be read well.
class PaperScroll extends StatelessWidget {
  const PaperScroll({super.key, required this.children, this.width = 620});

  final List<Widget> children;
  final double width;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      );
}
