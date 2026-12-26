import 'dart:convert';

import 'package:animal_sounds_flutter/album/index_tabs.dart';
import 'package:animal_sounds_flutter/album/sticker.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/gallery_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'screen_sizes.dart';

/// The album holds every animal once, on the page of its home.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);
  tearDown(() => AdService().resetEntitlementForTesting());

  Animal named(String name) =>
      AnimalRepository.animals.firstWhere((animal) => animal.name == name);

  /// As 1.7.2 writes it: heard, looked at, or both.
  Map<String, Object> record(
          {List<String> heard = const [], List<String> looked = const []}) =>
      {
        'animal_discoveries': jsonEncode({
          for (final name in {...heard, ...looked})
            '${named(name).index}': {
              'animalId': named(name).index,
              'soundListened': heard.contains(name),
              'infoVisited': looked.contains(name),
            },
        }),
      };

  Future<void> open(
    WidgetTester tester, {
    AnimalHome home = AnimalHome.house,
    Map<String, Object> saved = const {},
    Size size = const Size(360, 720),
    String language = 'tr-TR',
    bool adsRemoved = true,
  }) =>
      pumpPage(tester, AlbumPage(start: walk.indexOf(home)),
          language: language,
          width: size.width,
          height: size.height,
          saved: saved,
          adsRemoved: adsRemoved);

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  }

  List<Sticker> stickers(WidgetTester tester) =>
      tester.widgetList<Sticker>(find.byType(Sticker)).toList();

  Finder placeOf(String name) => find.byWidgetPredicate(
      (widget) => widget is Sticker && widget.animal.name == name);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('every animal has one place, on the page of its home',
      (tester) async {
    final met = <int>[];
    for (final home in walk) {
      await open(tester, home: home, size: const Size(800, 4000));
      for (final sticker in stickers(tester)) {
        expect(animalsOf(home), contains(sticker.animal));
        met.add(sticker.animal.index);
      }
      expect(stickers(tester), hasLength(animalsOf(home).length),
          reason: '$home');
      expect(find.text(home.labelKey.tr()), findsOneWidget);
      await close(tester);
    }
    expect(met, hasLength(AnimalRepository.animals.length));
    expect(met.toSet(), hasLength(met.length));
  });

  testWidgets('heard, looked at or both is found; the rest is missing',
      (tester) async {
    await open(tester,
        saved: record(heard: ['dog', 'cat'], looked: ['cat', 'mouse']));
    expect({
      for (final sticker in stickers(tester)) sticker.animal.name: sticker.found,
    }, {
      'dog': true, 'cat': true, 'mouse': true, //
      'canary': false, 'hamster': false, 'budgerigar': false,
    });
    expect(find.text('3/6'), findsOneWidget);
    expect(find.text('dog'.tr()), findsOneWidget);
    expect(find.text('hamster'.tr()), findsNothing,
        reason: 'the name would give the secret away');
    await close(tester);
  });

  testWidgets('a home with few animals fills its page with large stickers',
      (tester) async {
    for (final (size, wide) in const [
      (Size(360, 720), 118),
      (Size(800, 1280), 200),
      (Size(1280, 800), 130),
    ]) {
      await open(tester, size: size, adsRemoved: false);
      expect(stickers(tester), hasLength(6));
      for (final element in find.byType(Sticker).evaluate()) {
        final place = tester.getRect(find.byWidget(element.widget));
        expect(place.width, greaterThan(wide), reason: '$size');
        // The name is below it.
        expect(place.bottom + place.height * .15,
            lessThan(tester.getRect(find.byType(PageView)).bottom),
            reason: '$size');
      }
      await close(tester);
      AdService().resetEntitlementForTesting();
    }
  });

  testWidgets('a found animal opens its stage among those of its home',
      (tester) async {
    await open(tester, saved: record(heard: ['cat']));
    await tester.tap(placeOf('cat'));
    await settle(tester);
    final stage = tester.widget<StagePage>(find.byType(StagePage));
    expect(stage.animal.name, 'cat');
    expect(stage.animals, animalsOf(AnimalHome.house));
    await close(tester);
  });

  testWidgets('a missing animal leads to the place where it hides',
      (tester) async {
    await open(tester, home: AnimalHome.forest);
    final stops = stopsOf(AnimalHome.forest);
    final last = stops.last.animals.last;
    await tester.dragUntilVisible(placeOf(last.name),
        find.byType(GridView).first, const Offset(0, -200));
    await settle(tester);
    await tester.tap(placeOf(last.name));
    await settle(tester);
    final page = tester.widget<AnimalHomePage>(find.byType(AnimalHomePage));
    expect(page.home, AnimalHome.forest);
    expect(page.start, stops.length - 1);
    await close(tester);
  });

  testWidgets('an animal found meanwhile is stuck in on the way back',
      (tester) async {
    await open(tester, saved: record(heard: ['cat']));
    expect(tester.widget<Sticker>(placeOf('dog')).found, isFalse);
    final discovery =
        tester.element(find.byType(AlbumPage)).read<DiscoveryProvider>();
    await discovery.markSoundListened(named('dog').index);
    await tester.pump();
    expect(tester.widget<Sticker>(placeOf('dog')).found, isTrue);
    expect(find.text('2/6'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the tabs open their homes', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, size: const Size(360, 900));
    for (final home in [AnimalHome.ice, AnimalHome.farm, AnimalHome.city]) {
      final tab = find.descendant(
          of: find.byType(IndexTabs),
          matching: find.bySemanticsLabel(home.labelKey.tr()));
      // Not all of them fit below each other.
      await tester.dragUntilVisible(
          tab,
          find.byType(IndexTabs),
          Offset(0, home == AnimalHome.farm ? 120 : -120));
      await settle(tester);
      await tester.tap(tab);
      await settle(tester);
      expect(stickers(tester).map((sticker) => sticker.animal).toSet(),
          everyElement(isIn(animalsOf(home))), reason: home.name);
      expect(tester.getSemantics(tab),
          isSemantics(isSelected: true, isButton: true, hasTapAction: true));
    }
    semantics.dispose();
    await close(tester);
  });

  testWidgets('a finger turns the pages, in Arabic the other way round',
      (tester) async {
    for (final (language, way) in [('tr-TR', -1.0), ('ar-SA', 1.0)]) {
      await open(tester, language: language);
      await tester.fling(find.byType(PageView), Offset(250 * way, 0), 1200);
      await settle(tester);
      expect(stickers(tester).first.animal.name, 'cow', reason: language);
      await close(tester);
    }
  });

  testWidgets('leafing through all homes keeps no page far away',
      (tester) async {
    await open(tester);
    for (var i = 0; i < walk.length - 1; i++) {
      await tester.fling(find.byType(PageView), const Offset(-250, 0), 2500);
      await settle(tester);
    }
    expect(stickers(tester).map((sticker) => sticker.animal),
        everyElement(isIn(animalsOf(AnimalHome.ice))));
    expect(find.byType(Sticker, skipOffstage: false).evaluate().length,
        lessThan(30));
    await close(tester);
  });

  testWidgets('favourites, paintings and badges are one tap away',
      (tester) async {
    for (final size in [const Size(360, 720), const Size(800, 400)]) {
      for (final (icon, page) in [
        (Icons.favorite_rounded, FavoritesPage),
        (Icons.palette_rounded, GalleryPage),
        (Icons.emoji_events_rounded, AchievementsPage),
      ]) {
        await open(tester, size: size);
        await tester.tap(find.byIcon(icon));
        await settle(tester);
        expect(find.byType(page), findsOneWidget, reason: '$size');
        await close(tester);
      }
    }
  });

  testWidgets('it fits on every screen, in every language', (tester) async {
    for (final (size, _) in screenSizes) {
      for (final language in languages) {
        await open(tester,
            size: size,
            language: language,
            home: AnimalHome.jungle,
            saved: usedApp,
            adsRemoved: false);
        expect(tester.takeException(), isNull, reason: '$size $language');
        final screen = Offset.zero & size;
        for (final place in find.byType(Sticker).evaluate()) {
          final rect = tester.getRect(find.byWidget(place.widget));
          expect(rect.left >= screen.left && rect.right <= screen.right, isTrue,
              reason: '$size $language $rect');
          expect(rect.shortestSide, greaterThanOrEqualTo(48),
              reason: '$size $language');
        }
        await close(tester);
        AdService().resetEntitlementForTesting();
      }
    }
  });
}
