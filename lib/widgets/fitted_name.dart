import 'dart:math';

import 'package:flutter/material.dart';

/// A name that is made to fit the room it gets: in one line or, where that
/// leaves larger letters, in two. A word is never cut.
class FittedName extends StatelessWidget {
  const FittedName(this.name, {super.key, required this.style});

  final String name;
  final TextStyle style;

  /// A line may end after a space or a hyphen.
  static final RegExp _ends = RegExp('(?<=[ -])');

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, room) => FittedBox(
          fit: BoxFit.scaleDown,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: _widthIn(room, context)),
            child: Text(name, textAlign: TextAlign.center, style: _lines),
          ),
        ),
      );

  TextStyle get _lines => style.copyWith(height: 1.1);

  /// How wide a line may get before all of it is made smaller.
  double _widthIn(BoxConstraints room, BuildContext context) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    Size sizeOf(String text) {
      painter
        // The text takes from the page what its own style does not say.
        ..text = TextSpan(
            text: text, style: DefaultTextStyle.of(context).style.merge(_lines))
        ..layout();
      return painter.size;
    }

    double scaleOf(Size size) =>
        min(room.maxWidth / size.width, room.maxHeight / size.height);

    final line = sizeOf(name), words = name.split(_ends);
    var width = double.infinity;
    for (var i = 1; i < words.length; i++) {
      width = min(
          width,
          max(sizeOf(words.take(i).join().trimRight()).width,
              sizeOf(words.skip(i).join()).width));
    }
    painter.dispose();
    final two = Size(width, line.height * 2);
    return 1 + (scaleOf(two) > min(1, scaleOf(line)) ? two : line).width;
  }
}
