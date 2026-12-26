import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/stage/stage_facts.dart';
import 'package:animal_sounds_flutter/stage/stage_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screen_sizes.dart';

void main() {
  final boxes = [for (final a in AnimalRepository.animals) boxOf(a)];

  for (final (size, padding) in screenSizes) {
    for (final direction in TextDirection.values) {
      test('$size with $padding, ${direction.name}', () {
        final safe = padding.deflateRect(Offset.zero & size);
        for (final box in boxes) {
          final place = StageLayout(size, padding, box, direction);
          final controls = {
            'back': place.back,
            'heart': place.heart,
            'paw': place.paw,
            'previous': place.previous,
            'next': place.next,
            for (final (i, tool) in place.tools.indexed) 'tool $i': tool,
          };
          expect(place.tools, hasLength(3));
          for (final MapEntry(key: name, value: rect) in controls.entries) {
            expect(rect.shortestSide, greaterThanOrEqualTo(Touch.least),
                reason: name);
          }
          final all = {
            ...controls,
            'name': place.name,
            'fact': ?place.fact,
          }.entries.toList();
          for (final (i, a) in all.indexed) {
            expect(safe.contains(a.value.topLeft), isTrue, reason: a.key);
            expect(safe.inflate(.01).contains(a.value.bottomRight), isTrue,
                reason: '${a.key} ${a.value}');
            for (final b in all.skip(i + 1)) {
              expect(a.value.deflate(.01).overlaps(b.value), isFalse,
                  reason: '${a.key} ${a.value} and ${b.key} ${b.value}');
            }
          }

          final animal = place.animal;
          // A wide animal on a tall phone ends at the tools before that.
          expect(
              animal.height > size.height * .30 ||
                  animal.width > size.width * .73,
              isTrue,
              reason: 'animal $animal');
          expect(animal.width / animal.height,
              closeTo(box.width / box.height, .001));
          for (final entry in all) {
            expect(animal.deflate(.01).overlaps(entry.value), isFalse,
                reason: 'animal $animal and ${entry.key} ${entry.value}');
          }
          expect(safe.contains(animal.topLeft), isTrue);
          expect(place.feet, animal.bottomCenter);
        }
      });
    }
  }

  test('the fact gives way before the animal gets small', () {
    StageLayout on((Size, EdgeInsets) screen) => StageLayout(
        screen.$1, screen.$2, boxes.first, TextDirection.ltr);
    expect(on(screenSizes[3]).fact, isNotNull);
    expect(on(screenSizes[8]).fact, isNotNull);
    expect(on(screenSizes[2]).fact, isNotNull);
    // Where the tools need its room.
    expect(on(screenSizes[1]).fact, isNull);
    // Half of a split screen.
    expect(on((const Size(320, 420), screenSizes[1].$2)).fact, isNull);
  });

  test('from right to left everything is mirrored', () {
    const size = Size(360, 640), padding = EdgeInsets.only(top: 24);
    final ltr = StageLayout(size, padding, boxes.first, TextDirection.ltr);
    final rtl = StageLayout(size, padding, boxes.first, TextDirection.rtl);
    expect(rtl.back.right, size.width - ltr.back.left);
    expect(rtl.previous.right, size.width - ltr.previous.left);
    expect(rtl.tools.first.left, size.width - ltr.tools.first.right);
    expect(rtl.paw.center.dx, closeTo(size.width - ltr.paw.center.dx, .001));
  });
}
