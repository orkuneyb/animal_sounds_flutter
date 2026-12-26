import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/pages/coloring_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_pages.dart';
import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'quiz_harness.dart';
import 'system_bar_harness.dart';

/// What the new look of phase 6 may not change. The numbers were measured on
/// the pages as they were before it.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);
  tearDown(() => AdService().resetEntitlementForTesting());

  for (final (screen, canvas) in const [
    (Size(320, 480), Size(304, 216)),
    (Size(360, 640), Size(344, 376)),
    (Size(411, 915), Size(395, 651)),
    (Size(640, 360), Size(312, 238)),
    (Size(800, 1280), Size(784, 1016)),
  ]) {
    // 36 less in height since phase 7, whose tools are large enough for a
    // small child; on a phone that lies down they stand beside the canvas.
    testWidgets('there is room to paint on $screen',
        (tester) async {
      await pumpPage(
        tester,
        ColoringPage(animal: AnimalRepository.animals.first),
        language: 'de-DE',
        width: screen.width,
        height: screen.height,
        systemBar: 24,
        adsRemoved: false,
      );
      // What takes the finger, not the frame around it.
      final paper = tester.getSize(find.byWidgetPredicate(
          (widget) => widget is GestureDetector && widget.onPanStart != null));
      expect(paper.width, greaterThanOrEqualTo(canvas.width));
      expect(paper.height, greaterThanOrEqualTo(canvas.height));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
  }

  testWidgets('large letters take nothing from the room to paint',
      (tester) async {
    final rooms = <double>[];
    for (final scale in [1.0, 1.5, 2.0]) {
      await pumpPage(tester, ColoringPage(animal: AnimalRepository.animals.first),
          language: 'en-US', width: 360, height: 640, textScale: scale);
      rooms.add(tester
          .getSize(find.byWidgetPredicate((widget) =>
              widget is GestureDetector && widget.onPanStart != null))
          .height);
    }
    expect(rooms.toSet(), hasLength(1), reason: '$rooms');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('what a game is about has room to be read next to another app',
      (tester) async {
    for (final screen in const [
      Size(411, 420), Size(360, 400), Size(360, 300), Size(640, 360), //
    ]) {
      await pumpPage(tester, const QuizStartPage(),
          language: 'en-US', width: screen.width, height: screen.height);
      expect(
          tester
              .getSize(find.descendant(
                  of: find.byType(PaperSheet), matching: find.byType(Text)))
              .width,
          greaterThan(150),
          reason: '$screen');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('no page got a banner and none lost it', (tester) async {
    installBanners();
    final withBanner = <String>{};
    for (final page in appPages) {
      final widget = page();
      await pumpPage(tester, widget,
          language: 'en-US', width: 411, height: 915, adsRemoved: false);
      final banners = find.byType(BannerAdWidget).evaluate().length;
      expect(banners, lessThanOrEqualTo(1), reason: '${widget.runtimeType}');
      if (banners == 1) withBanner.add('${widget.runtimeType}');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
      AdService().resetEntitlementForTesting();
    }
    expect(withBanner, {
      // New in phase 7. The four places of the first page share its banner.
      'FrontPage',
      'AnimalsPage',
      'PaintChoicePage',
      'MapPage',
      'AnimalHomePage',
      'AnimalInfoPage',
      'AnimalListPage',
      'TodayPage',
      'GamesPage',
      'QuizStartPage',
      'AlbumPage',
      'FavoritesPage',
    });
  });

  testWidgets('a question and its answers are written as large as before',
      (tester) async {
    final h = await QuizHarness.pump(tester);
    // As it is painted: a box around it may have made it smaller.
    double sizeOf(String text) {
      final words = find.descendant(
          of: find.text(text), matching: find.byType(RichText));
      final shrunk = tester.getRect(words).height / tester.getSize(words).height;
      return tester.widget<RichText>(words).text.style!.fontSize! * shrunk;
    }

    expect(sizeOf(h.question.question), greaterThanOrEqualTo(20));
    for (final option in h.question.options) {
      expect(sizeOf(option), greaterThanOrEqualTo(16));
    }
    await h.close();
  });
}
