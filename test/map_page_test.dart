import 'dart:math';

import 'package:animal_sounds_flutter/map/map_layout.dart';
import 'package:animal_sounds_flutter/map/planet_model.dart';
import 'package:animal_sounds_flutter/map/planet_painter.dart';
import 'package:animal_sounds_flutter/map/planet_pictures.dart';
import 'package:animal_sounds_flutter/map/shelf.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/gear_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_ad_breaks.dart';
import 'layout_harness.dart';

const _screen = Size(360, 720);

/// A point on the ground of the home [away] places from the one on top.
Offset _land(double away, {TextDirection direction = TextDirection.ltr}) {
  final place = MapLayout(_screen, EdgeInsets.zero, direction, banner: false);
  final angle = place.way * away * MapLayout.slice;
  final point =
      place.centre + Offset(sin(angle), -cos(angle)) * place.radius * .95;
  expect((Offset.zero & _screen).contains(point), isTrue);
  return point;
}

String _name(int place) => PlanetModel.homeOf(place).labelKey.tr();

void main() {
  setUpAll(loadAppFonts);

  Future<FakeAdBreaks> open(
    WidgetTester tester, {
    int start = 0,
    bool holdAds = false,
    bool? adsRemoved = true,
    String language = 'en-US',
  }) async {
    final breaks = FakeAdBreaks(hold: holdAds);
    await pumpPage(tester, MapPage(start: start),
        language: language,
        width: _screen.width,
        height: _screen.height,
        adsRemoved: adsRemoved,
        breaks: breaks);
    return breaks;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  }

  testWidgets('the sign names the home on top and counts its animals',
      (tester) async {
    await open(tester, start: 3);
    final sign = tester.widget<HomeSign>(find.byType(HomeSign));
    expect(sign.name, _name(3));
    expect(sign.all, animalsOf(walk[3]).length);
    // The child of usedApp found the first 128 animals.
    expect(sign.found,
        animalsOf(walk[3]).where((animal) => animal.index < 128).length);
    await close(tester);
  });

  for (final (language, towards) in [('en-US', -1.0), ('ar-SA', 1.0)]) {
    testWidgets('a finger turns to the next home in $language', (tester) async {
      await open(tester, language: language);
      await tester.dragFrom(const Offset(180, 330), Offset(towards * 170, 0));
      await settle(tester);
      expect(find.text(_name(1)), findsOneWidget);
      await close(tester);
    });

    testWidgets('a tap on the home beside turns to it in $language',
        (tester) async {
      await open(tester, language: language);
      await tester.tapAt(_land(.72,
          direction:
              language == 'ar-SA' ? TextDirection.rtl : TextDirection.ltr));
      await settle(tester);
      expect(find.text(_name(1)), findsOneWidget);
      expect(find.byType(AnimalHomePage), findsNothing);
      await close(tester);
    });
  }

  testWidgets('the home on top opens',
      (tester) async {
    await open(tester, start: 5);
    await tester.tapAt(_land(0));
    await settle(tester);
    final home = tester.widget<AnimalHomePage>(find.byType(AnimalHomePage));
    expect(home.home, walk[5]);
    await close(tester);
  });

  testWidgets('the sign opens the home, too', (tester) async {
    await open(tester);
    await tester.tap(find.byType(HomeSign));
    await settle(tester);
    expect(find.byType(AnimalHomePage), findsOneWidget);
    await close(tester);
  });

  testWidgets('a break is offered once, on the way back from a home',
      (tester) async {
    final breaks = await open(tester);
    await tester.tapAt(_land(0));
    await settle(tester);
    expect(breaks.offered, 0);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(AnimalHomePage), findsNothing);
    expect(breaks.offered, 1);
    await close(tester);
  });

  testWidgets('the sky opens nothing', (tester) async {
    await open(tester);
    await tester.tapAt(const Offset(180, 120));
    await settle(tester);
    expect(find.byType(AnimalHomePage), findsNothing);
    expect(find.text(_name(0)), findsOneWidget);
    await close(tester);
  });

  final doors = <String, (Finder Function(), Type)>{
    'search': (() => find.byIcon(Icons.search_rounded), AnimalListPage),
    'settings': (() => find.byIcon(Icons.settings_rounded), GearPage),
    'today': (() => find.text('today'.tr()), TodayPage),
    'games': (() => find.text('tab_games'.tr()), GamesPage),
    'album': (() => find.text('album'.tr()), AlbumPage),
  };
  for (final MapEntry(key: name, value: (door, page)) in doors.entries) {
    testWidgets('$name leads to its page and back, without a break',
        (tester) async {
      final breaks = await open(tester);
      await tester.tap(door());
      await settle(tester);
      expect(find.byType(page), findsOneWidget);
      final back = find.byIcon(Icons.arrow_back_rounded).hitTestable();
      expect(back, findsOneWidget, reason: 'no way back for a small child');
      await tester.tap(back);
      await settle(tester);
      expect(find.byType(page), findsNothing);
      expect(breaks.offered, 0);
      await close(tester);
    });
  }

  testWidgets('nothing opens while an ad is about to cover the map',
      (tester) async {
    final breaks = await open(tester, holdAds: true);
    await tester.tapAt(_land(0));
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(breaks.adOpens, isTrue);

    await tester.tapAt(_land(0));
    await settle(tester);
    expect(find.byType(AnimalHomePage), findsNothing);
    for (final MapEntry(value: (door, page)) in doors.entries) {
      await tester.tap(door());
      await settle(tester);
      expect(find.byType(page), findsNothing);
    }

    breaks.close();
    await tester.tapAt(_land(0));
    await settle(tester);
    expect(find.byType(AnimalHomePage), findsOneWidget);
    await close(tester);
  });

  testWidgets('a window without a size at the start is drawn once it has one',
      (tester) async {
    await pumpPage(tester, const MapPage(),
        language: 'en-US', width: 0, height: 0);
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = _screen * 2;
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(find.byType(HomeSign), findsOneWidget);
    await close(tester);
  });

  testWidgets('prints and clouds are as sharp as the screen, also a new one',
      (tester) async {
    PlanetStamps stamps() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<PlanetPainter>()
        .single
        .stamps;
    await open(tester);
    final before = stamps().cloud.width;
    // A foldable is opened.
    tester.view.physicalSize = _screen * 4;
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(stamps().cloud.width, closeTo(before * 2, 2));
    await close(tester);
  });

  testWidgets('one banner, and none once ads are removed', (tester) async {
    await open(tester, adsRemoved: false);
    expect(find.byType(BannerAdWidget), findsOneWidget);
    await close(tester);
    await open(tester);
    expect(find.byType(BannerAdWidget), findsNothing);
    await close(tester);
  });

  testWidgets('a screen reader turns the planet and opens a home',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    final sign = find.semantics.byValue(RegExp('^${_name(0)}, '));
    expect(sign, findsOne);
    tester.semantics.increase(sign);
    await settle(tester);
    expect(find.text(_name(1)), findsOneWidget);
    tester.semantics.tap(find.semantics.byValue(RegExp('^${_name(1)}, ')));
    await settle(tester);
    expect(find.byType(AnimalHomePage), findsOneWidget);
    await close(tester);
    semantics.dispose();
  });

  testFits('the map', () => const MapPage(start: 6));
}
