import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/utils/animal_data_parser.dart';
import 'package:animal_sounds_flutter/utils/local_numbers.dart';
import 'package:animal_sounds_flutter/widgets/comparison_bar_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// Labels and bars on the compare page, above all for tiny animals.
void main() {
  Map<String, dynamic> texts(String language) => jsonDecode(
        File('assets/translations/$language.json').readAsStringSync(),
      ) as Map<String, dynamic>;

  test('a weight is given in the unit that suits it', () {
    expect(weightLabel(0, 'en_US'), '-');
    expect(weightLabel(0.000003, 'en_US'), '3 mg');
    expect(weightLabel(0.0001, 'en_US'), '100 mg');
    expect(weightLabel(0.001, 'en_US'), '1 g');
    expect(weightLabel(0.0125, 'en_US'), '12.5 g');
    expect(weightLabel(0.4, 'en_US'), '400 g');
    expect(weightLabel(1, 'en_US'), '1 kg');
    expect(weightLabel(3.5, 'en_US'), '3.5 kg');
    expect(weightLabel(5500, 'en_US'), '5.5 t');
  });

  test('no animal weighs nothing, in any language', () {
    for (final language in languages) {
      final text = texts(language);
      for (final animal in AnimalRepository.animals) {
        final label = weightLabel(
          AnimalDataParser.parseWeight(text[animal.weight] as String),
          'en_US',
        );
        expect(label, isNot(anyOf('-', startsWith('0 '))),
            reason: '${animal.name} in $language');
      }
    }
  });

  setUpAll(loadAppFonts);

  Future<void> compare(
    WidgetTester tester,
    String language,
    String left,
    String right, {
    double width = 360,
    double textScale = 1,
  }) async {
    FakeAudio.install();
    final text = texts(language);
    await pumpPage(tester, const ComparePage(),
        language: language, width: width, textScale: textScale);
    for (final name in [left, right]) {
      await tester.tap(find.text(text['compare_select'] as String).first);
      await tester.pumpAndSettle();
      final animal = find.descendant(
        of: find.byType(GridView),
        matching: find.text(text[name] as String),
      );
      await tester.scrollUntilVisible(
        animal,
        200,
        scrollable: find.descendant(
          of: find.byType(GridView),
          matching: find.byType(Scrollable),
        ),
      );
      // The list is still moving; a tap would only stop it.
      await tester.pumpAndSettle();
      await tester.tap(animal);
      await tester.pumpAndSettle();
    }
  }

  /// Widths of the left and right bar of the [row]th comparison.
  (double, double) bars(WidgetTester tester, int row) {
    final found = find.descendant(
      of: find.byType(ComparisonBarWidget, skipOffstage: false).at(row),
      matching: find.byType(TweenAnimationBuilder<double>, skipOffstage: false),
      skipOffstage: false,
    );
    return (
      tester.getSize(found.at(0)).width,
      tester.getSize(found.at(1)).width,
    );
  }

  const size = 0, weight = 1;

  for (final language in languages) {
    testWidgets('the longest words are not cut in two in $language',
        (tester) async {
      final text = texts(language);
      int longest(String words) => words
          .split(RegExp(r'[\s/-]+'))
          .fold(0, (most, word) => math.max(most, word.length));
      String animalWith(String Function(Animal animal) key) =>
          (AnimalRepository.animals.toList()
                ..sort((a, b) => longest(text[key(b)] as String)
                    .compareTo(longest(text[key(a)] as String))))
              .first
              .name;
      final left = animalWith((animal) => animal.habitat),
          right = animalWith((animal) => animal.diet);
      for (final (width, scale) in [(320.0, 1.0), (360.0, 1.3)]) {
        await compare(tester, language, left, right,
            width: width, textScale: scale);
        expect(tester.takeException(), isNull);
        final broken = brokenWords(tester);
        await scrollThrough(tester);
        broken.addAll(brokenWords(tester));
        // "Ernährungsbedürfnisse" would need letters too small to read.
        expect(broken.where((word) => word.length < 16), isEmpty,
            reason: '$width, ${scale}x');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('ant and elephant in $language', (tester) async {
      await compare(tester, language, 'ant', 'elephant');
      expect(find.text('3 mg'), findsOneWidget);
      expect(find.text('${localNumber(5.5, language)} t'), findsOneWidget);
      final (ant, elephant) = bars(tester, weight);
      expect(ant, greaterThan(3), reason: 'the bar can be seen');
      expect(ant, lessThan(elephant / 10));
      expect(tester.takeException(), isNull);
    });

    testWidgets('mouse and cat in $language', (tester) async {
      await compare(tester, language, 'mouse', 'cat');
      expect(find.text('21 g'), findsOneWidget);
      expect(find.text('${localNumber(3.5, language)} kg'), findsOneWidget);
      final (mouse, cat) = bars(tester, weight);
      expect(mouse, greaterThan(3));
      expect(mouse, lessThan(cat / 10));
      // 8.5 cm next to 48.5 cm needs no help and stays exact.
      final (short, long) = bars(tester, size);
      expect(short / long, closeTo(8.5 / 48.5, 0.001));
      expect(tester.takeException(), isNull);
    });
  }
}
