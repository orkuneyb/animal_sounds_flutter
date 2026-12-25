import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// How much two colours stand out from each other, from 1 to 21 (WCAG 2).
double contrast(Color a, Color b) {
  final light = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (light[1] + .05) / (light[0] + .05);
}

/// The colours that [widget] paints behind its child, none if it paints
/// nothing. A board has two: where its letters begin and where they end.
List<Color> _paintedBy(Widget widget) => switch (widget) {
      ColoredBox(:final color) => [color],
      DecoratedBox(
        decoration: BoxDecoration(:final gradient?),
        position: DecorationPosition.background
      ) =>
        gradient.colors,
      DecoratedBox(
        decoration: BoxDecoration(:final color?),
        position: DecorationPosition.background
      ) =>
        [color],
      DecoratedBox(decoration: ShapeDecoration(:final color?)) => [color],
      PhysicalShape(:final color) => [color],
      PhysicalModel(:final color) => [color],
      Material(:final color?, type: != MaterialType.transparency) => [color],
      CustomPaint(painter: SheetPainter()) => const [SheetPainter.color],
      CustomPaint(painter: LogPainter()) => const [Tones.heartwood],
      CustomPaint(painter: PlankPainter(:final wood)) => [
          wood.at(.25),
          wood.at(.8),
        ],
      _ => const [],
    };

/// What [element] is painted on, as far as the widgets around it and those
/// below it in a stack tell. Colours that let something through are mixed with
/// what is behind them.
List<Color> groundsOf(Element element) {
  final middle = _placeOf(element)!.center;
  final films = <Color>[];
  var grounds = <Color>[];

  /// True once the ground is found.
  bool take(Widget widget) {
    final painted = _paintedBy(widget);
    if (painted.isEmpty) return false;
    if (painted.length == 1 && painted.single.a < 1) {
      films.add(painted.single);
      return false;
    }
    grounds = painted;
    return true;
  }

  var inside = element;
  element.visitAncestorElements((ancestor) {
    if (ancestor.widget is Stack) {
      final below = <Element>[];
      var reached = false;
      ancestor.visitChildren((child) {
        reached = reached || child == inside;
        if (!reached) below.add(child);
      });
      for (final child in below.reversed) {
        for (final part in _partsAt(middle, child).reversed) {
          if (take(part.widget)) return false;
        }
      }
    }
    inside = ancestor;
    return !take(ancestor.widget);
  });
  return [
    for (final ground in grounds)
      films.reversed
          .fold(ground, (below, film) => Color.alphaBlend(film, below)),
  ];
}

Rect? _placeOf(Element element) {
  final box = element.renderObject;
  return box is RenderBox && box.hasSize
      ? MatrixUtils.transformRect(
          box.getTransformTo(null), Offset.zero & box.size)
      : null;
}

/// Everything in [element] that lies at [point], in the order it is painted.
List<Element> _partsAt(Offset point, Element element) {
  final parts = <Element>[];
  void look(Element part) {
    if (_placeOf(part)?.contains(point) ?? false) parts.add(part);
    part.visitChildren(look);
  }

  look(element);
  return parts;
}

/// Every text on the screen that is hard to read where it stands.
Set<String> faintTexts(WidgetTester tester, {double least = 4.5}) {
  final faint = <String>{};
  for (final element in find.byType(RichText).evaluate()) {
    final text = (element.widget as RichText).text;
    final words = text.toPlainText().trim();
    final style = text.style;
    if (words.isEmpty ||
        style?.color == null ||
        (style!.fontFamily ?? '').contains('MaterialIcons')) {
      continue;
    }
    // Letters with a rim on all four sides stand on their rim.
    final rim = style.shadows ?? const [];
    for (final ground
        in rim.length == 4 ? [rim.first.color] : groundsOf(element)) {
      final letters = Color.alphaBlend(style.color!, ground);
      final ratio = contrast(letters, ground);
      if (ratio < least) {
        faint.add('"$words" ${ratio.toStringAsFixed(2)}, '
            '${style.color!.toARGB32().toRadixString(16)} on '
            '${ground.toARGB32().toRadixString(16)}');
      }
    }
  }
  return faint;
}

/// Everything to press that a screen reader has no word for.
List<String> namelessButtons(WidgetTester tester) {
  final nameless = <String>[];
  void look(SemanticsNode node) {
    final data = node.getSemanticsData();
    if (data.hasAction(SemanticsAction.tap) &&
        // Its row is read out and pressed in its place.
        !node.isMergedIntoParent &&
        !data.flagsCollection.isTextField &&
        '${data.label}${data.value}${data.tooltip}'.trim().isEmpty) {
      nameless.add('nothing to read out for $node');
    }
    node.visitChildren((child) {
      look(child);
      return true;
    });
  }

  look(tester.binding.renderViews.single.owner!.semanticsOwner!
      .rootSemanticsNode!);
  return nameless;
}

/// Everything to press that is smaller than 48 dp. The edge of a list may cut
/// a button in half: then only its other side counts.
List<String> smallButtons(WidgetTester tester) {
  const least = 47.9;
  // What is left of the page around a window closes the window, however little
  // of it there is. The back key does, too.
  final words = MaterialLocalizations.of(
      tester.element(find.byType(Navigator).first));
  final around = {words.scrimLabel, words.modalBarrierDismissLabel};
  final small = <String>[];
  void look(SemanticsNode node) {
    node.visitChildren((child) {
      look(child);
      return true;
    });
    final data = node.getSemanticsData();
    if (!data.hasAction(SemanticsAction.tap) ||
        data.flagsCollection.isHidden ||
        around.contains(data.label) ||
        node.isMergedIntoParent) {
      return;
    }
    final clip = node.parentPaintClipRect ?? Rect.largest;
    final rect = node.rect;
    final cutHigh = rect.top <= clip.top || rect.bottom >= clip.bottom;
    final cutWide = rect.left <= clip.left || rect.right >= clip.right;
    var place = rect;
    for (SemanticsNode? at = node; at != null; at = at.parent) {
      if (at.transform case final transform?) {
        place = MatrixUtils.transformRect(transform, place);
      }
    }
    // The outermost node counts in the pixels of the screen.
    final size = place.size / tester.view.devicePixelRatio;
    if ((size.width < least && !cutWide) ||
        (size.height < least && !cutHigh)) {
      small.add('"${data.label}" is only ${size.width.toStringAsFixed(1)} x '
          '${size.height.toStringAsFixed(1)}');
    }
  }

  look(tester.binding.renderViews.single.owner!.semanticsOwner!
      .rootSemanticsNode!);
  return small;
}

/// Everything on the screen that is hard to read, has no word for a screen
/// reader or is too small for a finger. [gone] are words that may be faint,
/// because they are crossed out or closed.
List<String> flaws(WidgetTester tester, {Iterable<String> gone = const []}) => [
      for (final text in faintTexts(tester))
        if (!gone.any((word) => text.startsWith('"$word"'))) text,
      ...namelessButtons(tester),
      ...smallButtons(tester),
    ];
