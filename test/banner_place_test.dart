import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/nature/board_button.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/front_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/paint_choice_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'quiz_harness.dart' show QuizHarness;
import 'system_bar_harness.dart';

/// A child must not open an ad by mistake: a banner is never next to something
/// to tap, never where something to tap was a moment ago, and never under the
/// navigation bar of the system.
void main() {
  const distance = 16.0;
  const screens = [
    Size(360, 640), Size(411, 915), Size(800, 1280), Size(1280, 800), //
  ];

  final animal = AnimalRepository.animals.first;
  final pages = <String, Widget>{
    'animals': const AnimalListPage(),
    'album': const AlbumPage(),
    'today': const TodayPage(),
    'games': const GamesPage(),
    'animal info': AnimalInfoPage(animal: animal),
    'favourites': const FavoritesPage(),
    'quiz start': const QuizStartPage(),
    'map': const MapPage(),
    'first': const FrontPage(),
    'painting': const PaintChoicePage(),
    'meadow': const AnimalHomePage(AnimalHome.meadow),
  };

  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);
  tearDown(() => AdService().resetEntitlementForTesting());

  Future<void> open(
    WidgetTester tester,
    Widget page,
    Size screen, {
    double bar = 48,
    String language = 'de-DE',
    bool adsRemoved = false,
  }) =>
      pumpPage(tester, page,
          language: language,
          width: screen.width,
          height: screen.height,
          systemBar: bar,
          adsRemoved: adsRemoved);

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    AdService().resetEntitlementForTesting();
  }

  /// Everything to tap, as far as it is in view. A list may stop anywhere, so
  /// it counts down to its edges.
  Iterable<Rect> toTap(WidgetTester tester, Widget page) sync* {
    final screen = Offset.zero & tester.view.physicalSize / 2;
    final targets = find.descendant(
      of: find.byWidget(page),
      matching: find.byWidgetPredicate((widget) =>
          widget is Scrollable ||
          widget is GestureDetector && widget.onTap != null ||
          widget is InkResponse && widget.onTap != null),
    );
    for (final element in targets.evaluate()) {
      var rect = tester.getRect(find.byWidget(element.widget));
      final list = Scrollable.maybeOf(element);
      if (list != null) {
        rect = rect.intersect(tester.getRect(find.byWidget(list.widget)));
      }
      if (!rect.isEmpty && screen.overlaps(rect)) yield rect;
    }
  }

  // A child presses it without looking, and there is only one like it.
  testWidgets('the large button that starts the quiz is further away',
      (tester) async {
    installBanners();
    for (final screen in screens) {
      await open(tester, const QuizStartPage(), screen);
      final button = tester.getRect(find.byType(BoardButton));
      final ad = tester.getRect(find.byType(AdWidget));
      expect(ad.top - button.bottom, greaterThanOrEqualTo(2 * distance),
          reason: '$screen');
      await close(tester);
    }
  });

  for (final MapEntry(key: name, value: page) in pages.entries) {
    testWidgets('the banner of the $name page is away from what can be tapped',
        (tester) async {
      installBanners();
      for (final screen in screens) {
        for (final bar in [48.0, 80.0]) {
          await open(tester, page, screen, bar: bar);
          final ad = tester.getRect(find.byType(AdWidget));
          final where = '$screen with a bar of $bar, ad at $ad';
          expect(ad.height, 50);
          expect(ad.bottom, lessThanOrEqualTo(screen.height - bar),
              reason: where);
          final targets = toTap(tester, page).toList();
          expect(targets, isNotEmpty);
          for (final target in targets) {
            expect(target.overlaps(ad.inflate(distance - 0.01)), isFalse,
                reason: '$where, $target');
          }
          await close(tester);
        }
      }
    });

    testWidgets('nothing on the $name page moves when the banner arrives',
        (tester) async {
      final deliver = installBanners(hold: true);
      for (final screen in screens) {
        await open(tester, page, screen);
        expect(find.byType(AdWidget), findsNothing);
        final before = toTap(tester, page).toList();
        await deliver();
        await tester.pump();
        expect(find.byType(AdWidget), findsOneWidget);
        expect(toTap(tester, page).toList(), before, reason: '$screen');
        await close(tester);
      }
    });

    // The map has no list; map_layout_test tells how the planet grows, and
    // games_page_test how the boards do.
    if (name == 'map' || name == 'games') continue;

    testWidgets('the $name page keeps no room for a banner without ads',
        (tester) async {
      installBanners();
      for (final screen in screens) {
        await open(tester, page, screen);
        double listHeight() => tester
            .getRect(find
                .descendant(
                    of: find.byWidget(page), matching: find.byType(Scrollable))
                .last)
            .height;
        final withAds = listHeight();
        await close(tester);
        await open(tester, page, screen, adsRemoved: true);
        expect(find.byType(AdWidget), findsNothing);
        // The start button of the quiz keeps a small space below it.
        expect(listHeight(), greaterThanOrEqualTo(withAds + 42),
            reason: '$screen');
        await close(tester);
      }
    });
  }

  for (final language in languages) {
    testWidgets('both games and Start are in view on a small phone in $language',
        (tester) async {
      // 640 px less the 24 px of the status bar.
      const screen = Size(360, 616);
      for (final adsRemoved in [false, true]) {
        tester.view.padding =
            tester.view.viewPadding = const FakeViewPadding(bottom: 48);
        final quiz = await QuizHarness.pump(tester,
            page: const QuizStartPage(),
            size: screen,
            language: language,
            adsRemoved: adsRemoved);
        for (final text in [
          'start_quiz',
          'mode_quiz_title',
          'mode_sound_guess_title',
        ]) {
          expect(find.text(text.tr()).hitTestable(), findsOneWidget,
              reason: '$text, ads removed: $adsRemoved');
        }
        final start = tester.getRect(find.byType(BoardButton));
        expect(start.bottom,
            lessThanOrEqualTo(616 - 48 - (adsRemoved ? 0 : 50 + distance)));
        await quiz.close();
      }
    });
  }
}
