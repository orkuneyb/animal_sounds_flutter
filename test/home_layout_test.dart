import 'package:animal_sounds_flutter/home/home_layout.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screen_sizes.dart';

/// Where everything in a home has its place, on every kind of screen.
void main() {
  for (final (size, padding) in screenSizes) {
    for (final direction in TextDirection.values) {
      for (final banner in [true, false]) {
        test('$size with $padding, ${direction.name}, banner: $banner', () {
          final safe = padding.deflateRect(Offset.zero & size);
          final place = HomeLayout(size, padding, direction, banner: banner);

          final all = {
            'back': place.back,
            'sign': place.sign,
            'count': place.count,
            'dots': place.dots,
            'banner': ?place.banner,
          }.entries.toList();
          expect(place.back.shortestSide, greaterThanOrEqualTo(48));
          for (final (i, a) in all.indexed) {
            expect(safe.contains(a.value.topLeft), isTrue, reason: a.key);
            expect(safe.inflate(.01).contains(a.value.bottomRight), isTrue,
                reason: '${a.key} ${a.value}');
            expect(a.value.deflate(.01).overlaps(place.ground), isFalse,
                reason: '${a.key} ${a.value} lies on ${place.ground}');
            for (final b in all.skip(i + 1)) {
              expect(a.value.deflate(.01).overlaps(b.value), isFalse,
                  reason: '${a.key} ${a.value} and ${b.key} ${b.value}');
            }
          }

          // The walk goes over the whole width, under the finger as well.
          expect(place.ground.left, 0);
          expect(place.ground.width, size.width);

          expect(place.banner?.size, banner ? const Size(320, 50) : null);
          if (place.banner case final ad?) {
            expect(ad.inflate(15.99).overlaps(place.ground), isFalse);
            expect(ad.inflate(15.99).overlaps(place.back), isFalse);
          }

          for (var animals = 1; animals <= Stop.most; animals++) {
            final spots = place.spots(animals);
            expect(spots, hasLength(animals));
            for (final (i, spot) in spots.indexed) {
              final room = spot.room;
              expect(room.shortestSide, greaterThanOrEqualTo(48));
              expect(place.ground.inflate(.01).contains(room.topLeft), isTrue);
              expect(place.ground.inflate(.01).contains(room.bottomRight),
                  isTrue);
              expect(room.left, greaterThanOrEqualTo(safe.left));
              expect(room.right, lessThanOrEqualTo(safe.right + .01));
              expect(spot.near, inInclusiveRange(.8, 1));
              for (final other in spots.skip(i + 1)) {
                expect(room.deflate(.01).overlaps(other.room), isFalse,
                    reason: '$animals animals');
              }
            }
          }
        });
      }
    }
  }

  test('six animals stand two by two on a phone, three by three when wide', () {
    int inFirstRow(Size size) {
      final spots = HomeLayout(size, EdgeInsets.zero, TextDirection.ltr,
              banner: true)
          .spots(6);
      return spots
          .where((spot) => spot.room.top < spots.first.room.center.dy)
          .length;
    }

    expect(inFirstRow(const Size(360, 640)), 2);
    expect(inFirstRow(const Size(411, 914)), 2);
    expect(inFirstRow(const Size(800, 1280)), 2);
    expect(inFirstRow(const Size(1280, 800)), 3);
  });

  test('a row that is not full stands in the middle', () {
    final spots = HomeLayout(
            const Size(360, 640), EdgeInsets.zero, TextDirection.ltr,
            banner: true)
        .spots(5);
    expect(spots.last.room.center.dx, closeTo(180, .01));
  });

  test('those behind look smaller than those in front', () {
    final spots = HomeLayout(
            const Size(360, 640), EdgeInsets.zero, TextDirection.ltr,
            banner: true)
        .spots(6);
    expect(spots.first.near, lessThan(spots.last.near));
    expect(spots.last.near, 1);
  });

  test('the first animal stands where reading starts', () {
    HomeLayout on(TextDirection direction) =>
        HomeLayout(const Size(360, 640), EdgeInsets.zero, direction,
            banner: true);
    final ltr = on(TextDirection.ltr), rtl = on(TextDirection.rtl);
    expect(ltr.back.left, lessThan(ltr.count.left));
    expect(rtl.back.left, greaterThan(rtl.count.left));
    final left = ltr.spots(6).first.room, right = rtl.spots(6).first.room;
    expect(left.center.dx, lessThan(180));
    expect(right.center.dx, closeTo(360 - left.center.dx, .01));
    expect(right.top, left.top);
  });

  test('without ads the animals get the room of the banner', () {
    HomeLayout on({required bool banner}) => HomeLayout(
        const Size(360, 640), EdgeInsets.zero, TextDirection.ltr,
        banner: banner);
    expect(on(banner: false).ground.height,
        closeTo(on(banner: true).ground.height + 50, .01));
  });

  test('the landscape walks along with the animals and never ends', () {
    // Wide enough for three stops of 360.
    expect(HomeLayout.slide(width: 360, picture: 1500, stops: 3), (210, 360));
    // Too narrow: it goes from its edge to its edge.
    expect(HomeLayout.slide(width: 360, picture: 960, stops: 4), (0, 200));
    expect(HomeLayout.slide(width: 360, picture: 960, stops: 1), (300, 0));
  });
}
