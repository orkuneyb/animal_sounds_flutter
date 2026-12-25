import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/widgets/fitted_name.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';

/// Names below small pictures: as large as the room allows.
void main() {
  setUpAll(loadAppFonts);

  const room = Size(92, 24), size = 15.0;

  Future<void> show(WidgetTester tester, String Function() name,
          {String language = 'tr-TR'}) =>
      pumpPage(
        tester,
        // The page adds its own letter spacing to a text.
        Scaffold(
          body: Center(
            child: Builder(
              builder: (_) => SizedBox.fromSize(
                size: room,
                child: FittedName(name(), style: inkText(size)),
              ),
            ),
          ),
        ),
        language: language,
        width: 360,
      );

  /// How large the letters are on the screen.
  double lettersOn(WidgetTester tester) {
    final text = find.byType(Text);
    return tester.getRect(text).width / tester.getSize(text).width * size;
  }

  int linesOf(WidgetTester tester, Finder text) =>
      (tester.getSize(text).height / (size * 1.1)).round();
  int linesOn(WidgetTester tester) => linesOf(tester, find.byType(Text));

  testWidgets('a short name keeps its size and its one line', (tester) async {
    for (final name in ['Aslan', 'Ak baba']) {
      await show(tester, () => name);
      expect(lettersOn(tester), size);
      expect(linesOn(tester), 1);
    }
  });

  testWidgets('a long name of several words gets two lines', (tester) async {
    await show(tester, () => 'african_wild_dog'.tr());
    expect(linesOn(tester), 2);
    expect(lettersOn(tester), greaterThan(10));
  });

  testWidgets('one long word is not cut in two', (tester) async {
    await show(tester, () => 'Schneeleopardenbaby');
    expect(linesOn(tester), 1);
    expect(tester.getRect(find.byType(Text)).width,
        lessThanOrEqualTo(room.width + .01));
  });

  for (final language in languages) {
    testWidgets('every name can be read in $language', (tester) async {
      await pumpPage(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                for (final animal in AnimalRepository.animals)
                  Builder(
                    builder: (_) => SizedBox.fromSize(
                      size: room,
                      child: FittedName(animal.name.tr(), style: inkText(size)),
                    ),
                  ),
              ],
            ),
          ),
        ),
        language: language,
        width: 360,
      );
      for (final element in find.byType(Text).evaluate()) {
        final text = find.byWidget(element.widget);
        final place = tester.getRect(text);
        final letters = place.width / tester.getSize(text).width * size;
        final name = (element.widget as Text).data!;
        expect(letters, greaterThan(8), reason: name);
        if (!name.contains(RegExp('[ -]'))) {
          expect(linesOf(tester, text), 1, reason: '$name is cut');
        }
        expect(place.width, lessThanOrEqualTo(room.width + .01));
        expect(place.height, lessThanOrEqualTo(room.height + .01));
      }
    });
  }
}
