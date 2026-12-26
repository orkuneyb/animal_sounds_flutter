import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// The share by which [painter]'s text has to be made smaller so that no word
/// is wider than a line of [width]: 1 if all words fit. A line may also end
/// after a hyphen and after a slash.
///
/// Letters below .7 of their normal size are harder to read than a word in two
/// parts, so a word that would need them is left out of this.
double shareForWholeWords(TextPainter painter, double width) {
  final text = painter.text! as TextSpan;
  final part = TextPainter(
    textDirection: painter.textDirection,
    textScaler: painter.textScaler,
    locale: painter.locale,
  );
  final size = text.style!.fontSize!, large = painter.textScaler.scale(size);
  var share = 1.0;
  for (final word in text.text!.split(RegExp(r'(?<=[-/])|\s+'))) {
    part
      ..text = TextSpan(text: word, style: text.style)
      ..layout();
    if (part.width <= width) continue;
    // A little less than the exact share: widths are rounded, and the distance
    // between the letters stays as it is where only the letters get smaller.
    final needed = width / part.width * .98;
    if (large * needed >= size * .7) share = min(share, needed);
  }
  part.dispose();
  return share;
}

/// A text of any number of lines in which no word is cut in two: where the
/// longest word is wider than a line, the whole text is drawn smaller.
class WholeWords extends SingleChildRenderObjectWidget {
  WholeWords(
    String text, {
    super.key,
    required TextStyle style,
    TextAlign? textAlign,
  }) : super(child: Text(text, style: style, textAlign: textAlign));

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWholeWords();
}

class _RenderWholeWords extends RenderProxyBox {
  double _scale = 1;

  /// How wide the text is laid out to be drawn [width] wide.
  double _full(double width) {
    // Quick, and right unless a word has a hyphen.
    if (child!.getMinIntrinsicWidth(double.infinity) <= width) return width;
    final paragraph = child! as RenderParagraph;
    final painter = TextPainter(
      text: paragraph.text,
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
      locale: paragraph.locale,
    );
    final share = shareForWholeWords(painter, width);
    painter.dispose();
    return width / share;
  }

  static double _share(double width, double full) =>
      full.isFinite && full > 0 ? width / full : 1;

  /// What the text is laid out in to fill [constraints] when it is drawn.
  BoxConstraints _forText(BoxConstraints constraints) {
    final full = _full(constraints.maxWidth);
    return BoxConstraints(
        minWidth: min(full,
            constraints.minWidth / _share(constraints.maxWidth, full)),
        maxWidth: full);
  }

  Matrix4 get _shrink => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) {
    final full = _full(width);
    return child!.getMaxIntrinsicHeight(full) * _share(width, full);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final inner = _forText(constraints);
    return constraints.constrain(child!.getDryLayout(inner) *
        _share(constraints.maxWidth, inner.maxWidth));
  }

  @override
  double? computeDryBaseline(
      BoxConstraints constraints, TextBaseline baseline) {
    final inner = _forText(constraints);
    final line = child!.getDryBaseline(inner, baseline);
    return line == null
        ? null
        : line * _share(constraints.maxWidth, inner.maxWidth);
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final line = child!.getDistanceToActualBaseline(baseline);
    return line == null ? null : line * _scale;
  }

  @override
  void performLayout() {
    final inner = _forText(constraints);
    _scale = _share(constraints.maxWidth, inner.maxWidth);
    child!.layout(inner, parentUsesSize: true);
    size = constraints.constrain(child!.size * _scale);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_scale == 1) return super.paint(context, offset);
    layer = context.pushTransform(needsCompositing, offset, _shrink,
        super.paint, oldLayer: layer as TransformLayer?);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_shrink);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
          transform: _shrink,
          position: position,
          hitTest: (result, position) =>
              child!.hitTest(result, position: position));
}
