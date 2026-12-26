import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/daily_discovery_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/stage/animal_photo.dart';
import 'package:animal_sounds_flutter/stage/stage_parts.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'quiz_harness.dart' show finishSpeech;

/// What a child who cannot read hears on the pages without a game.
void main() {
  setUpAll(loadAppFonts);

  late FakeAudio audio;
  setUp(() => audio = FakeAudio.install());

  final dog = AnimalRepository.familiarFirst.first;

  Future<void> open(WidgetTester tester, Widget page) async {
    await pumpPage(tester, page, language: 'tr-TR', width: 411, height: 915);
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.tap(what);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  testWidgets('the photo of an animal answers with its call', (tester) async {
    await open(tester, AnimalInfoPage(animal: dog));
    // A fact that is being read gives way to it.
    await tap(tester, find.text('info_lives'.tr()));
    expect(audio.spoken, hasLength(1));
    final stops = audio.speechStops;
    await tap(tester, find.byType(PhotoPrint));
    expect(audio.playing, [dog.soundPath.split('/').last]);
    expect(audio.speechStops, greaterThan(stops));
    expect(find.byIcon(Icons.stop_circle_rounded), findsNothing);

    // And the other way round.
    await tap(tester, find.text('info_eats'.tr()));
    expect(audio.playing, isEmpty);
    expect(audio.spoken, hasLength(2));
    expect(find.byIcon(Icons.stop_circle_rounded), findsOneWidget);
    await finishSpeech();
    await tester.pump();
    expect(find.byIcon(Icons.stop_circle_rounded), findsNothing);
    await close(tester);
  });

  testWidgets('so does the photo of the animal of the day', (tester) async {
    await open(tester, const DailyDiscoveryPage());
    await tap(tester, find.byType(PhotoPrint));
    expect(audio.playing, hasLength(1));
    await close(tester);
  });

  testWidgets('the fact on the stage is read on a tap, and the paw ends it',
      (tester) async {
    await open(tester, StagePage(animal: dog));
    audio.finish();
    await tester.pump();
    await tap(tester, find.byType(StageNote));
    expect(audio.spoken, hasLength(1));
    expect(audio.spokenIn, ['tr']);
    expect(audio.playing, isEmpty);

    final stops = audio.speechStops;
    await tap(tester, find.byType(CallPaw));
    expect(audio.speechStops, greaterThan(stops));
    expect(audio.playing, hasLength(1));
    await close(tester);
  });

  testWidgets('comparing says what to do and is silent once it is done',
      (tester) async {
    await open(tester, const ComparePage());
    expect(audio.spoken, ['game_compare_desc'.tr()]);
    final stops = audio.speechStops;
    await tap(tester, find.text('compare_select'.tr()).first);
    expect(audio.speechStops, greaterThan(stops));
    await close(tester);
  });
}
