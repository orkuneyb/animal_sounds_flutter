import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/stage/animal_photo.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// Until both animals are there, the two places for them are all there is to
/// do: they fill the page and stir.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);

  final cards = find.byType(PhotoPrint);

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  for (final size in const [
    Size(320, 568), Size(360, 640), Size(411, 915), Size(740, 360), //
    Size(800, 1280), Size(1280, 800),
  ]) {
    testWidgets('two large places on $size', (tester) async {
      await pumpPage(tester, const ComparePage(),
          language: 'de-DE', width: size.width, height: size.height);
      await tester.pump(const Duration(milliseconds: 600));
      expect(cards, findsNWidgets(2));
      var area = 0.0;
      for (var i = 0; i < 2; i++) {
        final card = tester.getSize(cards.at(i));
        area += card.width * card.height;
        final on = tester.getRect(cards.at(i));
        expect(on.bottom, lessThanOrEqualTo(size.height));
        expect(find.ancestor(of: cards.at(i), matching: find.byType(Stirs)),
            findsOneWidget);
      }
      expect(area / (size.width * size.height), greaterThan(.40));
      await close(tester);
    });
  }

  testWidgets('the first animal is as large, and with the second the facts come',
      (tester) async {
    await pumpPage(tester, const ComparePage(),
        language: 'en-US', width: 411, height: 915);
    await tester.pump(const Duration(milliseconds: 600));
    final before = tester.getSize(cards.first);

    Future<void> choose(String name) async {
      await tester.tap(find.text('compare_select'.tr()).first);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.text(name).last);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await choose('Cat');
    expect(tester.getSize(cards.first), before);
    expect(find.text('compare_play_both'.tr()), findsNothing);
    await choose('Dog');
    expect(find.text('compare_play_both'.tr()), findsOneWidget);
    expect(find.text('compare_select'.tr()), findsNothing);
    expect(tester.getSize(cards.first).height, lessThan(before.height));
    await close(tester);
  });
}
