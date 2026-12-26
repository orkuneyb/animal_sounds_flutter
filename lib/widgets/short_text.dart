import 'package:flutter/material.dart';

/// Whether [text] fits into [lines] lines, or into [height], where a line is
/// [width] wide.
bool textFits(
  BuildContext context,
  String text,
  TextStyle style, {
  required double width,
  double height = double.infinity,
  int? lines,
}) {
  final painter = TextPainter(
    // The text takes from the page what its own style does not say.
    text: TextSpan(
        text: text, style: DefaultTextStyle.of(context).style.merge(style)),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
    maxLines: lines,
  )..layout(maxWidth: width);
  final fits = !painter.didExceedMaxLines && painter.height <= height;
  painter.dispose();
  return fits;
}

/// [style] with letters so small that the longest word of [text] fits into a
/// line [width] wide.
TextStyle _wholeWords(
    BuildContext context, String text, TextStyle style, double width) {
  final painter = TextPainter(
    text: TextSpan(
        text: text, style: DefaultTextStyle.of(context).style.merge(style)),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
  )..layout();
  final longest = painter.minIntrinsicWidth;
  painter.dispose();
  // The distance between the letters stays as it is, so a little less than
  // the exact share.
  return longest <= width
      ? style
      : style.copyWith(fontSize: style.fontSize! * width / longest * .98);
}

/// A text in at most [lines] lines: all of it, else its first sentence, else
/// as many whole words as there is room for.
class ShortText extends StatelessWidget {
  const ShortText(this.text,
      {super.key, required this.lines, required this.style});

  final String text;
  final int lines;
  final TextStyle style;

  /// After the end of a sentence, also of an Arabic or a Hindi one.
  static final RegExp _sentences = RegExp(r'(?<=[.!?؟।])\s+');
  static final RegExp _lastWord = RegExp(r'[\s,;:]+[^\s]*$');

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, room) {
          final fitting = _wholeWords(context, text, style, room.maxWidth);
          return Text(
            _shorten((text) => textFits(context, text, fitting,
                width: room.maxWidth, lines: lines)),
            maxLines: lines,
            overflow: TextOverflow.ellipsis,
            style: fitting,
          );
        },
      );

  String _shorten(bool Function(String) fits) {
    if (fits(text)) return text;
    var words = text.split(_sentences).first;
    if (fits(words)) return words;
    while (words.contains(_lastWord)) {
      words = words.replaceFirst(_lastWord, '');
      if (fits('$words…')) return '$words…';
    }
    return text;
  }
}
