import 'package:animal_sounds_flutter/map/map_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screen_sizes.dart';

/// Where everything on the map has its place, on every kind of screen.
void main() {
  for (final (size, padding) in screenSizes) {
    for (final direction in TextDirection.values) {
      for (final banner in [true, false]) {
        test('$size with $padding, ${direction.name}, banner: $banner', () {
          final safe = padding.deflateRect(Offset.zero & size);
          final place = MapLayout(size, padding, direction, banner: banner);

          final buttons = {
            'search': place.search,
            'settings': place.settings,
            for (final (i, item) in place.shelf.indexed) 'shelf $i': item,
          };
          final all = {
            ...buttons,
            'sign': place.sign,
            'banner': ?place.banner,
          }.entries.toList();
          for (final MapEntry(key: name, value: rect) in buttons.entries) {
            expect(rect.shortestSide, greaterThanOrEqualTo(48), reason: name);
          }
          for (final (i, a) in all.indexed) {
            expect(safe.contains(a.value.topLeft), isTrue, reason: a.key);
            expect(safe.inflate(.01).contains(a.value.bottomRight), isTrue,
                reason: '${a.key} ${a.value}');
            for (final b in all.skip(i + 1)) {
              expect(a.value.deflate(.01).overlaps(b.value), isFalse,
                  reason: '${a.key} ${a.value} and ${b.key} ${b.value}');
            }
          }

          expect(place.banner?.size, banner ? const Size(320, 50) : null);
          if (place.banner case final ad?) {
            for (final entry in all) {
              if (entry.value == ad) continue;
              expect(ad.inflate(15.99).overlaps(entry.value), isFalse,
                  reason: '${entry.key} is next to the banner');
            }
            expect(ad.inflate(15.99).overlaps(place.land), isFalse);
          }

          // The drawings stand on the horizon, above the sign.
          expect(place.horizon, closeTo(place.centre.dy - place.radius, .001));
          expect(place.land.bottom, closeTo(place.horizon, .001));
          expect(place.land.height, greaterThan(size.height * .2),
              reason: '${place.land}');
          expect(place.sign.top, greaterThan(place.horizon));
          expect(place.sign.height, greaterThanOrEqualTo(44));
          expect(place.shelfTop, greaterThan(place.sign.bottom));
        });
      }
    }
  }

  // Next to another app a window can be as low as 220.
  for (final width in [320.0, 411.0, 640.0]) {
    for (var height = 220.0; height < 480; height += 10) {
      test('a window of $width x $height keeps a planet and its buttons', () {
        const padding = EdgeInsets.only(top: 24);
        final place = MapLayout(
            Size(width, height), padding, TextDirection.ltr, banner: true);
        expect(place.radius, greaterThan(60));
        expect(place.land.height, greaterThan(12));
        for (final item in place.shelf) {
          expect(item.shortestSide, greaterThanOrEqualTo(48));
          expect(item.bottom, lessThanOrEqualTo(height));
        }
        if (height >= 240) {
          expect(place.sign.bottom, lessThan(place.shelfTop));
        }
        // The planet comes before the ad.
        if (place.banner != null) {
          expect(place.land.height, greaterThan(height * .1));
          expect(place.radius, greaterThan(100));
        }
      });
    }
  }

  test('on a wide screen the banner stands between the corner buttons', () {
    for (final (size, padding) in screenSizes) {
      final place = MapLayout(size, padding, TextDirection.ltr, banner: true);
      final between = place.banner!.top < place.search.bottom;
      expect(between, size.width - padding.horizontal >= 480, reason: '$size');
    }
  });

  test('search is where reading starts', () {
    MapLayout on(TextDirection direction) => MapLayout(
        const Size(360, 640), EdgeInsets.zero, direction, banner: true);
    final ltr = on(TextDirection.ltr), rtl = on(TextDirection.rtl);
    expect(ltr.search.left, lessThan(ltr.settings.left));
    expect(rtl.search, ltr.settings);
    expect(rtl.settings, ltr.search);
    expect(rtl.shelf, ltr.shelf.reversed);
    expect(ltr.way, 1);
    expect(rtl.way, -1);
  });
}
