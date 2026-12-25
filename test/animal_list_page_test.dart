import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/widgets/animal_picture.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'screen_sizes.dart';

/// All animals, and the way to one by its name.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);
  tearDown(() => AdService().resetEntitlementForTesting());

  Future<void> open(WidgetTester tester,
          {String language = 'tr-TR',
          Size size = const Size(360, 720),
          double systemBar = 0,
          double textScale = 1,
          bool adsRemoved = true}) =>
      pumpPage(tester, const AnimalListPage(),
          language: language,
          width: size.width,
          height: size.height,
          systemBar: systemBar,
          textScale: textScale,
          adsRemoved: adsRemoved);

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  }

  /// How many animals the list has, in view or not.
  int count(WidgetTester tester) => tester
      .widget<GridView>(find.byType(GridView))
      .childrenDelegate
      .estimatedChildCount!;

  Finder tile(String name) => find.descendant(
      of: find.byType(GridView), matching: find.text(name.tr()));

  testWidgets('all 153 animals are there before a name is written',
      (tester) async {
    await open(tester);
    expect(count(tester), AnimalRepository.animals.length);
    expect(tile('dog'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a name is found with small letters and without accents',
      (tester) async {
    for (final (language, written, name) in [
      ('tr-TR', 'KOPEK', 'dog'),
      ('ru-RU', 'лев', 'lion'),
      ('de-DE', 'lowe', 'lion'),
    ]) {
      await open(tester, language: language);
      await tester.enterText(find.byType(TextField), written);
      await tester.pump();
      expect(tile(name), findsOneWidget, reason: '$language $written');
      expect(count(tester), lessThan(10));
      await close(tester);
    }
  });

  testWidgets('a name that no animal has says so', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump();
    expect(find.text('no_results_found'.tr()), findsOneWidget);
    expect(find.byType(GridView), findsNothing);
    await close(tester);
  });

  testWidgets('a group shows its animals; a name is looked for in all',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    final birds = find.bySemanticsLabel(AnimalGroup.birds.labelKey.tr());
    await tester.tap(birds);
    await tester.pump();
    expect(count(tester), AnimalRepository.inGroup(AnimalGroup.birds).length);
    expect(tester.getSemantics(birds), isSemantics(isSelected: true));

    await tester.enterText(find.byType(TextField), 'dog'.tr());
    await tester.pump();
    expect(tile('dog'), findsOneWidget);
    expect(tester.getSemantics(birds), isSemantics(isSelected: false));

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(count(tester), AnimalRepository.animals.length);

    await tester.enterText(find.byType(TextField), 'dog'.tr());
    await tester.tap(birds);
    await tester.pump();
    expect(count(tester), AnimalRepository.inGroup(AnimalGroup.birds).length);
    expect(find.descendant(
            of: find.byType(TextField), matching: find.text('dog'.tr())),
        findsNothing);
    semantics.dispose();
    await close(tester);
  });

  testWidgets('a name is found by any of its words', (tester) async {
    await open(tester, language: 'en-US');
    await tester.enterText(find.byType(TextField), 'bear');
    await tester.pump();
    expect(tile('polar_bear'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the animal on the button of a group is one of the group',
      (tester) async {
    await open(tester);
    for (final group in AnimalGroup.values) {
      final picture = tester.widget<AnimalPicture>(find.descendant(
          of: find.byWidgetPredicate((widget) =>
              widget is Pressable &&
              widget.semanticLabel == group.labelKey.tr()),
          matching: find.byType(AnimalPicture)));
      expect(
          AnimalRepository.inGroup(group).map((animal) => animal.imagePath),
          contains(picture.imagePath),
          reason: '$group');
    }
    await close(tester);
  });

  testWidgets('other animals are shown from the first one on', (tester) async {
    await open(tester);
    await tester.drag(find.byType(GridView), const Offset(0, -900));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.bySemanticsLabel(AnimalGroup.wild.labelKey.tr()));
    await tester.pump();
    final first = AnimalRepository.inGroup(AnimalGroup.wild).first;
    expect(tile(first.name).hitTestable(), findsOneWidget);
    await close(tester);
  });

  testWidgets('a tap opens the stage among the animals that are shown',
      (tester) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel(AnimalGroup.farm.labelKey.tr()));
    await tester.pump();
    final List<Animal> farm = AnimalRepository.inGroup(AnimalGroup.farm);
    await tester.tap(tile(farm.first.name));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final stage = tester.widget<StagePage>(find.byType(StagePage));
    expect(stage.animal, farm.first);
    expect(stage.animals, farm);
    await close(tester);
  });

  testWidgets('a favourite has its heart', (tester) async {
    await open(tester);
    expect(
        find.descendant(
            of: find.byType(GridView),
            matching: find.byIcon(Icons.favorite_rounded)),
        findsWidgets);
    await close(tester);
  });

  testWidgets('the keyboard moves neither the banner nor the list',
      (tester) async {
    await open(tester, adsRemoved: false);
    final banner = tester.getRect(find.byType(BannerAdWidget));
    final list = tester.getRect(find.byType(GridView));
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    await tester.pump();
    expect(tester.getRect(find.byType(BannerAdWidget)), banner);
    expect(tester.getRect(find.byType(GridView)), list);
    await close(tester);
  });

  testWidgets('it fits on every screen, in every language', (tester) async {
    for (final (size, bars) in screenSizes) {
      for (final language in languages) {
        await open(tester,
            language: language,
            size: size,
            systemBar: bars.bottom,
            textScale: 1.3,
            adsRemoved: false);
        expect(tester.takeException(), isNull, reason: '$size $language');
        expect(tester.getSize(find.byType(TextField)).width,
            greaterThanOrEqualTo(150), reason: '$size $language');
        expect(tester.getRect(find.byType(GridView)).height, greaterThan(90),
            reason: '$size $language');
        await close(tester);
        AdService().resetEntitlementForTesting();
      }
    }
  });
}
