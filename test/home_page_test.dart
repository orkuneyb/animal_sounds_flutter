import 'package:animal_sounds_flutter/home/home_model.dart';
import 'package:animal_sounds_flutter/home/home_painters.dart';
import 'package:animal_sounds_flutter/home/resident.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/nature/paw.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// A walk through a home: who hides, who is out, and where a tap leads.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);

  Future<void> open(
    WidgetTester tester,
    AnimalHome home, {
    int start = 0,
    String language = 'en-US',
    bool? adsRemoved = true,
    Map<String, Object>? saved,
  }) =>
      pumpPage(tester, AnimalHomePage(home, start: start),
          language: language,
          width: 360,
          height: 720,
          adsRemoved: adsRemoved,
          saved: saved);

  Future<void> settle(WidgetTester tester, [int steps = 30]) async {
    for (var i = 0; i < steps; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  }

  List<Animal> inView(WidgetTester tester) => [
        for (final resident
            in tester.widgetList<Resident>(find.byType(Resident)))
          resident.animal,
      ];

  Finder residentOf(Animal animal) => find.byWidgetPredicate((widget) =>
      widget is Resident && widget.animal.index == animal.index);

  HomeModel modelOf(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<ResidentPainter>()
      .first
      .model;

  testWidgets('those that were found say their name, the others show a paw',
      (tester) async {
    // The child of usedApp found the first 128 animals.
    await open(tester, AnimalHome.meadow, start: 2);
    final here = stopsOf(AnimalHome.meadow)[2].animals;
    expect(inView(tester), here);
    await settle(tester, 60); // What is saved is read after the first frame.
    final model = modelOf(tester);
    var hidden = 0;
    for (final animal in here) {
      final found = animal.index < 128;
      if (!found) hidden++;
      expect(model.out(animal.index), found ? 1 : 0, reason: animal.name);
      expect(
        find.descendant(
            of: residentOf(animal), matching: find.text(animal.name.tr())),
        found ? findsOneWidget : findsNothing,
      );
      expect(
        find.descendant(
            of: residentOf(animal),
            matching: find.byWidgetPredicate((widget) =>
                widget is CustomPaint && widget.painter is PawPainter)),
        found ? findsNothing : findsOneWidget,
      );
    }
    expect(hidden, inExclusiveRange(0, here.length));
    await close(tester);
  });

  testWidgets('the sign names the home and counts all of its animals',
      (tester) async {
    await open(tester, AnimalHome.meadow);
    final all = animalsOf(AnimalHome.meadow);
    final found = all.where((animal) => animal.index < 128).length;
    expect(find.text(AnimalHome.meadow.labelKey.tr()), findsOneWidget);
    expect(find.text('$found/${all.length}'), findsOneWidget);
    await close(tester);
  });

  for (final (language, towards) in [('en-US', -1.0), ('ar-SA', 1.0)]) {
    testWidgets('a tap opens the right animal in every stop in $language',
        (tester) async {
      await open(tester, AnimalHome.sea, language: language);
      final stops = stopsOf(AnimalHome.sea);
      for (final (i, stop) in stops.indexed) {
        expect(inView(tester), stop.animals);
        for (final animal in stop.animals) {
          await tester.tap(residentOf(animal));
          await settle(tester, 12);
          final stage = tester.widget<StagePage>(find.byType(StagePage));
          expect(stage.animal, animal);
          expect(stage.animals, animalsOf(AnimalHome.sea));
          await tester.binding.handlePopRoute();
          await settle(tester, 12);
          expect(find.byType(StagePage), findsNothing);
          expect(inView(tester), stop.animals, reason: 'the same stop');
        }
        if (i == stops.length - 1) break;
        await tester.dragFrom(const Offset(180, 400), Offset(towards * 260, 0));
        await settle(tester);
      }
      await close(tester);
    });
  }

  testWidgets('an animal that was met comes out when the child is back',
      (tester) async {
    await open(tester, AnimalHome.house, saved: {});
    final cat = animalsOf(AnimalHome.house)[1];
    final model = modelOf(tester);
    expect(model.out(cat.index), 0);
    expect(find.text('0/6'), findsOneWidget);
    await tester.tap(residentOf(cat));
    await settle(tester);
    expect(find.byType(StagePage), findsOneWidget);
    expect(model.out(cat.index), 0, reason: 'nobody would see it');

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(model.out(cat.index), 0);
    await settle(tester, 12);
    expect(model.out(cat.index), inExclusiveRange(0, 1));
    await settle(tester);
    expect(model.out(cat.index), 1);
    expect(find.text('1/6'), findsOneWidget);
    expect(find.text(cat.name.tr()), findsOneWidget);
    await close(tester);
  });

  testWidgets('two fingers open one animal', (tester) async {
    await open(tester, AnimalHome.house);
    final animals = animalsOf(AnimalHome.house);
    // Both are down before the first one goes up. The navigator lets go of the
    // second as soon as a page opens.
    final first =
        await tester.startGesture(tester.getCenter(residentOf(animals[0])));
    final second = await tester
        .startGesture(tester.getCenter(residentOf(animals[1])), pointer: 9);
    await tester.pump(const Duration(milliseconds: 60));
    await first.up();
    await second.up();
    await settle(tester);
    expect(find.byType(StagePage, skipOffstage: false), findsOneWidget);
    await close(tester);
  });

  testWidgets('a print for every stop, the one of this stop in dark',
      (tester) async {
    await open(tester, AnimalHome.meadow);
    int current() {
      final prints = tester.widget<WalkPrints>(find.byType(WalkPrints));
      expect(prints.stops, stopsOf(AnimalHome.meadow).length);
      return prints.current;
    }

    expect(current(), 0);
    await tester.dragFrom(const Offset(180, 400), const Offset(-260, 0));
    await settle(tester);
    expect(current(), 1);
    await close(tester);
    await open(tester, AnimalHome.house);
    expect(find.byType(WalkPrints), findsNothing, reason: 'only one stop');
    await close(tester);
  });

  testWidgets('back leads out of the home', (tester) async {
    await open(tester, AnimalHome.house);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(
        builder: (_) => const AnimalHomePage(AnimalHome.ice)));
    await settle(tester);
    expect(find.text(AnimalHome.ice.labelKey.tr()), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded).hitTestable());
    await settle(tester);
    expect(find.text(AnimalHome.ice.labelKey.tr()), findsNothing);
    await close(tester);
  });

  testWidgets('one banner, and none once ads are removed', (tester) async {
    await open(tester, AnimalHome.house, adsRemoved: false);
    expect(find.byType(BannerAdWidget), findsOneWidget);
    await close(tester);
    await open(tester, AnimalHome.house);
    expect(find.byType(BannerAdWidget), findsNothing);
    await close(tester);
  });

  testWidgets('a screen reader hears every animal and opens it',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, AnimalHome.house, saved: {});
    for (final animal in animalsOf(AnimalHome.house)) {
      expect(find.semantics.byLabel(animal.name.tr()), findsOne);
    }
    tester.semantics.tap(
        find.semantics.byLabel(animalsOf(AnimalHome.house)[2].name.tr()));
    await settle(tester);
    expect(tester.widget<StagePage>(find.byType(StagePage)).animal,
        animalsOf(AnimalHome.house)[2]);
    await close(tester);
    semantics.dispose();
  });

  testWidgets('with reduced motion nobody moves', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(tester, AnimalHome.house);
    final model = modelOf(tester);
    await settle(tester);
    expect(model.calm, isTrue);
    expect(model.time, 0);
    await close(tester);
  });

  // The longest names of animals, and the longest walk.
  testFits('the forest', () => const AnimalHomePage(AnimalHome.forest));
  testFits('the savanna',
      () => const AnimalHomePage(AnimalHome.savanna, start: 2));
}
