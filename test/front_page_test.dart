import 'package:animal_sounds_flutter/front/animal_card.dart';
import 'package:animal_sounds_flutter/front/front_bar.dart';
import 'package:animal_sounds_flutter/front/round_card.dart';
import 'package:animal_sounds_flutter/games/game_board.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/pages/animals_page.dart';
import 'package:animal_sounds_flutter/pages/front_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/paint_choice_page.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fake_ads.dart';
import 'audio_fakes.dart';
import 'fakes/fake_ad_breaks.dart';
import 'layout_harness.dart';

/// The four places of the first page.
void main() {
  setUpAll(loadAppFonts);
  late FakeAudio audio;
  setUp(() => audio = FakeAudio.install());
  tearDown(() => AdService().resetEntitlementForTesting());

  const pages = {
    Place.animals: AnimalsPage,
    Place.explore: MapPage,
    Place.paint: PaintChoicePage,
    Place.play: GamesPage,
  };
  const known = {'reminder_offer_shown': true, AnimalsPage.handSeenKey: true};

  Future<void> open(
    WidgetTester tester, {
    FakeAdBreaks? breaks,
    bool adsRemoved = true,
    Size screen = const Size(360, 720),
    String language = 'tr-TR',
    bool moves = true,
  }) =>
      pumpPage(tester, const FrontPage(),
          language: language,
          width: screen.width,
          height: screen.height,
          systemBar: 48,
          adsRemoved: adsRemoved,
          saved: known,
          breaks: breaks);

  Finder door(Place place) => find.descendant(
        of: find.byType(FrontBar),
        matching: find.byWidgetPredicate((widget) =>
            widget is Pressable && widget.semanticLabel == place.word.tr()),
      );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  testWidgets('each picture opens its place, and only that one is built',
      (tester) async {
    await open(tester);
    expect(find.byType(AnimalsPage), findsOneWidget);
    for (final MapEntry(key: place, value: page) in pages.entries) {
      await tester.tap(door(place));
      await settle(tester);
      for (final other in pages.values) {
        expect(find.byType(other, skipOffstage: false),
            other == page ? findsOneWidget : findsNothing,
            reason: '$other at $place');
      }
    }
    await close(tester);
  });

  testWidgets('a break is offered between two places, not on the open one',
      (tester) async {
    final breaks = FakeAdBreaks(hold: true);
    await open(tester, breaks: breaks);
    await tester.tap(door(Place.animals));
    expect(breaks.offered, 0);
    await tester.tap(door(Place.paint));
    await settle(tester);
    expect(breaks.offered, 1);
    expect(find.byType(PaintChoicePage), findsNothing,
        reason: 'the ad comes first');
    breaks.close();
    await settle(tester);
    expect(find.byType(PaintChoicePage), findsOneWidget);
    await close(tester);
  });

  testWidgets('an ad between two places never opens on the tap itself',
      (tester) async {
    final breaks = FakeAdBreaks(hold: true)..waiting = true;
    await open(tester, breaks: breaks);
    await tester.tap(door(Place.paint));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(RoundCard), findsOneWidget);
    expect(breaks.offered, 0);
    // A child that drums on the picture opens nothing.
    for (var i = 0; i < 3; i++) {
      await tester.tapAt(const Offset(230, 640));
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(breaks.offered, 0);
    for (var i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(breaks.offered, 1);
    breaks.close();
    await settle(tester);
    expect(find.byType(RoundCard), findsNothing);
    expect(find.byType(PaintChoicePage), findsOneWidget);
    await close(tester);
  });

  testWidgets('the board of the paintings leads to the same place as the bar',
      (tester) async {
    final breaks = FakeAdBreaks();
    await open(tester, breaks: breaks);
    await tester.tap(door(Place.play));
    await settle(tester);
    await tester.tap(find.widgetWithText(GameBoard, 'game_coloring'.tr()));
    await settle(tester);
    expect(find.byType(PaintChoicePage), findsOneWidget);
    expect(find.byType(FrontBar), findsOneWidget, reason: 'no page of its own');
    expect(tester.widget<FrontBar>(find.byType(FrontBar)).open, Place.paint);
    expect(breaks.offered, 2);
    await close(tester);
  });

  testWidgets('the back button leads home without a break', (tester) async {
    final breaks = FakeAdBreaks();
    await open(tester, breaks: breaks);
    await tester.tap(door(Place.play));
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(AnimalsPage), findsOneWidget);
    expect(breaks.offered, 1, reason: 'the way there only');
    await close(tester);
  });

  testWidgets('a sound ends when the place is left', (tester) async {
    await open(tester);
    await tester.tap(find.byType(AnimalCard).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(audio.playing, isNotEmpty);
    await tester.tap(door(Place.play));
    await settle(tester);
    expect(audio.playing, isEmpty);
    await close(tester);
  });

  testWidgets('the animals are found where they were left', (tester) async {
    await open(tester);
    await tester.drag(find.byType(GridView), const Offset(0, -900));
    await tester.pump(const Duration(seconds: 1));
    double offset() => tester
        .state<ScrollableState>(find.descendant(
            of: find.byType(GridView), matching: find.byType(Scrollable)))
        .position
        .pixels;
    final left = offset();
    expect(left, greaterThan(500));
    await tester.tap(door(Place.play));
    await settle(tester);
    await tester.tap(door(Place.animals));
    await settle(tester);
    expect(offset(), left);
    await close(tester);
  });

  testWidgets('one banner goes along, and no place asks for another',
      (tester) async {
    final ads = FakeAds.install();
    await open(tester, adsRemoved: false);
    await settle(tester);
    expect(ads.banners, hasLength(1));
    for (final place in [...Place.values, ...Place.values.reversed]) {
      await tester.tap(door(place));
      await settle(tester);
      expect(find.byType(BannerAdWidget), findsOneWidget, reason: '$place');
    }
    expect(ads.banners, hasLength(1));
    await close(tester);
    ads.remove();
  });

  for (final screen in const [
    Size(320, 568), Size(360, 640), Size(360, 800), Size(800, 1280), //
    Size(1280, 800),
  ]) {
    testWidgets('what a child taps is large and apart on $screen',
        (tester) async {
      for (final language in ['tr-TR', 'ar-SA']) {
        for (final place in [Place.animals, Place.paint]) {
          await open(tester,
              screen: screen, language: language, adsRemoved: false);
          if (place != Place.animals) {
            await tester.tap(door(place));
            await settle(tester);
          }
          final things = <Rect>[];
          for (final element in find.byType(TouchFrame).evaluate()) {
            final whole = tester.getRect(find.byWidget(element.widget));
            expect(whole.shortestSide, greaterThanOrEqualTo(Touch.least - .01),
                reason: '$whole');
            // As far as it can be seen: a list may stop anywhere.
            final list = Scrollable.maybeOf(element);
            final seen = list == null
                ? whole
                : whole.intersect(
                    tester.getRect(find.byWidget(list.widget)));
            if (seen.width > 0 && seen.height > 0) things.add(seen);
          }
          expect(things.length, greaterThan(8));
          for (final (i, a) in things.indexed) {
            for (final b in things.skip(i + 1)) {
              expect(a.inflate(Touch.gap / 2 - .01)
                  .overlaps(b.inflate(Touch.gap / 2 - .01)), isFalse,
                  reason: '$a and $b on $screen, $place');
            }
          }
          await close(tester);
          AdService().resetEntitlementForTesting();
        }
      }
    });

    testWidgets('the banner is far from the cards and the pictures on $screen',
        (tester) async {
      for (final place in Place.values) {
        await open(tester, screen: screen, adsRemoved: false);
        await tester.tap(door(place));
        await settle(tester);
        final ad = tester.getRect(find.byType(BannerAdWidget));
        final far = ad.inflate(31.9);
        expect(far.overlaps(tester.getRect(find.byType(FrontBar))), isFalse);
        final list = find.byType(GridView);
        if (list.evaluate().isNotEmpty) {
          expect(far.overlaps(tester.getRect(list)), isFalse,
              reason: '$place on $screen');
        }
        await close(tester);
        AdService().resetEntitlementForTesting();
      }
    });
  }

  for (final language in languages) {
    testWidgets('the words of the four places fit in $language',
        (tester) async {
      await open(tester, language: language, screen: const Size(320, 568));
      expect(tester.takeException(), isNull);
      for (final place in Place.values) {
        expect(find.text(place.word.tr()), findsOneWidget);
      }
      await close(tester);
    });
  }
}
