import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/nature/home_look.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/paw.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';

/// How much two colours stand out from each other, from 1 to 21 (WCAG 2).
double contrast(Color a, Color b) {
  final light = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (light[1] + .05) / (light[0] + .05);
}

Future<void> pumpAlone(
  WidgetTester tester,
  Widget child, {
  double width = 320,
  double textScale = 1,
  TextDirection direction = TextDirection.ltr,
}) async {
  tester.view
    ..physicalSize = Size(width, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: Size(width, 640),
        textScaler: TextScaler.linear(textScale),
      ),
      child: Directionality(
        textDirection: direction,
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  ));
}

/// The longest name of an animal in [language].
String longestName(String language) {
  final texts = jsonDecode(
          File('assets/translations/$language.json').readAsStringSync())
      as Map<String, dynamic>;
  return AnimalRepository.animals
      .map((animal) => texts[animal.name] as String)
      .reduce((a, b) => b.length > a.length ? b : a);
}

void main() {
  setUpAll(loadAppFonts);

  test('every home has its look, and its two guests live there', () {
    for (final home in AnimalHome.values) {
      final guests = HomeLook.of(home).guests;
      expect(guests, hasLength(2), reason: home.name);
      for (final guest in guests) {
        final animal =
            AnimalRepository.animals.singleWhere((a) => a.name == guest);
        expect(animal.home, home, reason: guest);
      }
    }
  });

  test('no two homes have the same ground', () {
    final grounds = {
      for (final home in AnimalHome.values) HomeLook.of(home).ground,
    };
    expect(grounds, hasLength(AnimalHome.values.length));
  });

  test('carved letters stand out from the wood', () {
    expect(contrast(Tones.carved, Tones.plank), greaterThan(4));
  });

  for (final language in languages) {
    testWidgets('the longest name shrinks to fit a sign, $language',
        (tester) async {
      final name = longestName(language);
      await pumpAlone(
        tester,
        SizedBox(width: 200, child: PlankSign(name, size: 32)),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      final sign = tester.getRect(find.byType(PlankSign));
      final text = tester.getRect(find.text(name));
      expect(sign.width, lessThanOrEqualTo(200));
      expect(text.left, greaterThan(sign.left));
      expect(text.right, lessThan(sign.right));
      expect(text.top, greaterThanOrEqualTo(sign.top));
      expect(text.bottom, lessThanOrEqualTo(sign.bottom));
      // One line: a second one would not be readable on a board.
      expect(tester.widget<Text>(find.text(name)).maxLines, 1);
    });
  }

  for (final (end, direction, tip) in [
    (PlankEnd.end, TextDirection.ltr, 1),
    (PlankEnd.end, TextDirection.rtl, -1),
    (PlankEnd.start, TextDirection.ltr, -1),
    (PlankEnd.start, TextDirection.rtl, 1),
    (PlankEnd.none, TextDirection.rtl, 0),
  ]) {
    testWidgets('an arrow board points $tip for $end in $direction',
        (tester) async {
      await pumpAlone(
        tester,
        Plank(point: end, child: const SizedBox(width: 60, height: 40)),
        direction: direction,
      );

      final paint = tester.widget<CustomPaint>(find.descendant(
        of: find.byType(Plank),
        matching: find.byType(CustomPaint),
      ));
      expect((paint.painter! as PlankPainter).tip, tip);
    });
  }

  testWidgets('a small log button still has room for a finger',
      (tester) async {
    var taps = 0;
    await pumpAlone(
      tester,
      LogButton(
        size: 40,
        icon: Icons.palette_rounded,
        label: 'Paint',
        onTap: () => taps++,
      ),
    );

    final size = tester.getSize(find.byType(LogButton));
    expect(size.shortestSide, greaterThanOrEqualTo(48));
    // A finger that lands on its edge counts.
    await tester.tapAt(
        tester.getTopLeft(find.byType(LogButton)) + const Offset(2, 2));
    expect(taps, 1);
    expect(
      tester.getSemantics(find.byType(LogButton)),
      isSemantics(label: 'Paint', isButton: true, hasTapAction: true),
    );
  });

  test('a paw stays inside its box at every size', () {
    for (final side in [12.0, 48.0, 200.0]) {
      final box = Offset.zero & Size(side, side * .94);
      final paw = pawPath(box).getBounds();
      final room = box.inflate(side * .04);
      expect(room.contains(paw.topLeft), isTrue, reason: '$paw in $box');
      expect(room.contains(paw.bottomRight), isTrue, reason: '$paw in $box');
      expect(paw.width, greaterThan(side * .8));
      expect(max(paw.top, 0), lessThan(side * .1));
    }
  });
}
