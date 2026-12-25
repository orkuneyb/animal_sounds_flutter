import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/coloring_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/sound_library.dart';
import 'package:animal_sounds_flutter/stage/stage_parts.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'audio_fake_ads.dart';
import 'audio_fakes.dart';
import 'layout_harness.dart';

/// The page of one animal, used as a child uses it.
void main() {
  late FakeAudio audio;
  late FakeAds ads;

  setUpAll(loadAppFonts);
  setUp(() {
    audio = FakeAudio.install();
    ads = FakeAds.install();
  });
  tearDown(() {
    AdService().resetEntitlementForTesting();
    SoundLibrary.setForTest(null);
    ads.remove();
  });

  Animal animal(String name) =>
      AnimalRepository.animals.singleWhere((a) => a.name == name);

  final paw = find.byType(CallPaw);
  Finder board(PlankEnd end) => find.byWidgetPredicate(
      (widget) => widget is NeighbourBoard && widget.end == end);
  Finder button(IconData icon) => find.widgetWithIcon(LogButton, icon);
  String shown(WidgetTester tester) =>
      tester.widget<PlankSign>(find.byType(PlankSign)).text;
  T provider<T>(WidgetTester tester) =>
      tester.element(find.byType(StagePage)).read<T>();
  int listens(WidgetTester tester) =>
      provider<UsageStatsProvider>(tester).soundsListened;

  Future<void> open(
    WidgetTester tester, {
    String first = 'lion',
    List<String>? among,
    String language = 'en-US',
    bool adsRemoved = true,
    Map<String, Object> saved = const {},
    DateTime Function() clock = DateTime.now,
  }) async {
    await pumpPage(
      tester,
      StagePage(
        animal: animal(first),
        animals: among == null ? null : [for (final a in among) animal(a)],
      ),
      language: language,
      width: 360,
      adsRemoved: adsRemoved,
      saved: saved,
      clock: clock,
    );
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(audio.playing, isEmpty);
    expect(tester.takeException(), isNull);
  }

  testWidgets('the paw calls the animal from the start of its sound',
      (tester) async {
    await open(tester);
    expect(audio.started, ['lion.mp3']);
    audio.finish();
    await tester.pump();
    await tester.tap(paw);
    await tester.pump(const Duration(milliseconds: 50));
    expect(audio.started, ['lion.mp3', 'lion.mp3']);
    expect(audio.playing, ['lion.mp3']);
    await close(tester);
  });

  testWidgets('the animal itself is a button, too', (tester) async {
    await open(tester);
    await tester.tapAt(tester.getRect(find.byType(StagePage)).center);
    await tester.pump(const Duration(milliseconds: 50));
    expect(audio.started, hasLength(2));
    await close(tester);
  });

  testWidgets('ten quick taps are one sound and one listen', (tester) async {
    await open(tester);
    final before = listens(tester);
    expect(before, 1);
    for (var i = 0; i < 10; i++) {
      await tester.tap(paw);
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(audio.playing, ['lion.mp3']);
    expect(listens(tester), before);

    audio.finish();
    await tester.pump();
    await tester.tap(paw);
    await tester.pump(const Duration(milliseconds: 50));
    expect(listens(tester), before + 1);
    await close(tester);
  });

  testWidgets('the boards lead round in a circle', (tester) async {
    await open(tester, among: ['lion', 'cow', 'duck']);
    final names = [shown(tester)];
    for (var i = 0; i < 3; i++) {
      await tester.tap(board(PlankEnd.end));
      await tester.pump(const Duration(milliseconds: 200));
      names.add(shown(tester));
    }
    expect(names, ['Lion', 'Cow', 'Duck', 'Lion']);
    await tester.tap(board(PlankEnd.start));
    await tester.pump(const Duration(milliseconds: 200));
    expect(shown(tester), 'Duck');
    expect(audio.playing, ['duck.mp3']);
    // Each one counts, although the sound before it was cut off.
    expect(provider<DiscoveryProvider>(tester).soundListenedCount, 3);
    expect(listens(tester), 5);
    await close(tester);
  });

  testWidgets('quick steps end with the sound of the animal shown',
      (tester) async {
    await open(tester, among: ['lion', 'cow', 'duck']);
    await tester.tap(board(PlankEnd.end));
    await tester.tap(board(PlankEnd.end));
    await tester.pump(const Duration(milliseconds: 200));
    expect(shown(tester), 'Duck');
    expect(audio.playing, ['duck.mp3']);
    await close(tester);
  });

  for (final (language, way, next) in [
    ('en-US', -200.0, 'Cow'),
    ('en-US', 200.0, 'Duck'),
    ('ar-SA', 200.0, 'بقرة'),
  ]) {
    testWidgets('a swipe by $way in $language shows $next', (tester) async {
      await open(tester, among: ['lion', 'cow', 'duck'], language: language);
      await tester.fling(find.byType(StagePage), Offset(way, 0), 1000);
      await tester.pump(const Duration(milliseconds: 200));
      expect(shown(tester), next);
      await close(tester);
    });
  }

  testWidgets('one animal alone has no neighbours', (tester) async {
    await open(tester, among: ['lion']);
    expect(find.byType(NeighbourBoard), findsNothing);
    await tester.fling(find.byType(StagePage), const Offset(-200, 0), 1000);
    await tester.pump(const Duration(milliseconds: 200));
    expect(audio.started, hasLength(1));
    await close(tester);
  });

  testWidgets('without a sound the paw rests and nothing is counted',
      (tester) async {
    SoundLibrary.setForTest({'lion'});
    await open(tester, first: 'ant');
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
    expect(button(Icons.mic_rounded), findsNothing);
    await tester.tap(paw, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 50));
    expect(audio.started, isEmpty);
    expect(listens(tester), 0);
    expect(
        provider<DiscoveryProvider>(tester).soundListenedCount, 0);
    await close(tester);
  });

  testWidgets('the heart keeps the animal as a favourite', (tester) async {
    await open(tester);
    await tester.tap(button(Icons.favorite_border_rounded));
    await tester.pump(const Duration(milliseconds: 200));
    expect(provider<FavoritesProvider>(tester).isFavorite(animal('lion').index),
        isTrue);
    expect(button(Icons.favorite_rounded), findsOneWidget);
    await close(tester);
  });

  for (final (icon, page) in [
    (Icons.menu_book_rounded, AnimalInfoPage),
    (Icons.palette_rounded, ColoringPage),
  ]) {
    testWidgets('$page opens and the sound ends', (tester) async {
      await open(tester);
      await tester.tap(button(icon));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(page), findsOneWidget);
      expect(audio.playing, isEmpty);
      await close(tester);
    });
  }

  testWidgets('shows no ad, however many animals were opened', (tester) async {
    var now = DateTime(2026);
    await open(tester,
        adsRemoved: false,
        clock: () => now,
        saved: {'ad_breaks': '{"animals":9}'});
    now = now.add(const Duration(minutes: 5));
    for (var i = 0; i < 16; i++) {
      await tester.tap(board(PlankEnd.end));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(audio.started, hasLength(17));
    expect(find.byType(BannerAdWidget), findsNothing);
    expect(ads.banners, isEmpty);
    // One may be fetched for the way back to the map; none comes here.
    await ads.loaded(ads.interstitials.single);
    await tester.tap(board(PlankEnd.end));
    await tester.pump(const Duration(seconds: 1));
    expect(ads.shown, isEmpty);
    await close(tester);
  });

  testWidgets('a screen reader finds and presses every button',
      (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester, among: ['lion', 'cow']);
    for (final label in [
      'Play Sound',
      'Lion',
      'Back',
      'Next page: Cow',
      'Previous page: Cow',
    ]) {
      expect(find.bySemanticsLabel(label), findsAtLeast(1), reason: label);
    }
    audio.finish();
    await tester.pump();
    tester.semantics.tap(find.semantics.byLabel('Play Sound'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(audio.started, hasLength(2));
    handle.dispose();
    await close(tester);
  });

  testWidgets('the longest facts fit', (tester) async {
    for (final language in languages) {
      for (final name in ['cat', 'stag_beetle', 'hippopotamus']) {
        await pumpPage(tester, StagePage(animal: animal(name)),
            language: language, width: 320, textScale: 1.3);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$name, $language');
      }
    }
    await close(tester);
  });
}
