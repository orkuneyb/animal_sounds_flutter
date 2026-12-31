import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/theme.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_breaks.dart';
import 'package:animal_sounds_flutter/widgets/after_rest.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart' show loadAppFonts;
import 'quiz_harness.dart' show finishSpeech;

const screens = [
  Size(360, 640),
  Size(411, 731),
  Size(851, 393),
  Size(768, 1024),
  Size(1280, 800),
];

void main() {
  late FakeAudio audio;

  // The app's own font, so that the measured names are the real ones.
  setUpAll(loadAppFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    audio = FakeAudio.install();
  });

  void useScreen(WidgetTester tester, Size size) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
  }

  Future<GameProvider> openGame(WidgetTester tester, {double textScale = 1}) async {
    final game = GameProvider(random: Random(3));
    addTearDown(game.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: game),
          Provider(create: (_) => AdBreaks()),
        ],
        child: MaterialApp(
          theme: natureTheme(),
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: child!,
          ),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const SoundGuessGamePage(),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return game;
  }

  /// Leaves the game and lets its last timers run out.
  Future<void> leave(WidgetTester tester) async {
    final page = find.byType(SoundGuessGamePage);
    if (page.evaluate().isNotEmpty) Navigator.pop(tester.element(page));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  void expectAnswersVisible(WidgetTester tester, GameProvider game, Size screen) {
    for (final animal in game.currentOptions) {
      final name = find.text(animal.name);
      expect(name, findsOneWidget, reason: '${animal.name} on $screen');
      final picture = find.byWidgetPredicate((widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == animal.imagePath);
      expect(picture, findsOneWidget, reason: '${animal.name} on $screen');

      final area = (Offset.zero & screen).inflate(0.01);
      for (final part in [name, picture]) {
        final rect = tester.getRect(part);
        expect(area.contains(rect.topLeft) && area.contains(rect.bottomRight),
            isTrue,
            reason: '${animal.name} at $rect on $screen');
      }
      expect(tester.getSize(picture).shortestSide, greaterThan(70),
          reason: '${animal.name} on $screen');

      final text = tester.renderObject<RenderParagraph>(
        find.descendant(of: name, matching: find.byType(RichText)),
      );
      expect(text.didExceedMaxLines, isFalse, reason: animal.name);
      // Here the name is a key: "japanese_macaque" stands for two words. The
      // real names are looked at below, in every language.
      if (animal.name.contains('_')) continue;
      expect(text.getMinIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(text.constraints.maxWidth + 0.01),
          reason: '${animal.name} is broken inside a word');
    }
  }

  for (final screen in screens) {
    testWidgets(
        'all four answers and names fit on ${screen.width.toInt()}x${screen.height.toInt()}',
        (tester) async {
      useScreen(tester, screen);
      final game = await openGame(tester);
      for (var round = 0; round < 25; round++) {
        game.pickNextRound();
        await tester.pump();
        expectAnswersVisible(tester, game, screen);
      }
      expect(tester.takeException(), isNull);
      await leave(tester);
    });

    testWidgets(
        'a wrong answer shows everything on ${screen.width.toInt()}x${screen.height.toInt()}',
        (tester) async {
      useScreen(tester, screen);
      final game = await openGame(tester);
      final wrong = game.currentOptions
          .firstWhere((animal) => animal.index != game.correctAnimal!.index);
      await tester.pump(AfterRest.rest);
      await tester.pump();
      await tester.tap(find.text(wrong.name));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      final again = tester.getRect(find.text('play_again'));
      final home = tester.getRect(find.text('sound_guess_go_home'));
      expect(again.top, greaterThan(0));
      expect(home.bottom, lessThan(screen.height));

      await tester.tap(find.text('play_again'));
      await tester.pump();
      expect(game.isGameOver, isFalse);
      await leave(tester);
    });
  }

  testWidgets('the answers fit with large system text', (tester) async {
    const screen = Size(360, 640);
    useScreen(tester, screen);
    final game = await openGame(tester, textScale: 1.6);
    expectAnswersVisible(tester, game, screen);
    expect(tester.takeException(), isNull);
    await leave(tester);
  });

  test('every animal name fits its card in every language', () {
    // The narrowest card: two next to each other on a 360 wide phone.
    const space = Size(135, 32);
    final files = Directory('assets/translations')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.json'));
    expect(files, hasLength(8));
    for (final file in files) {
      final texts = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      for (final animal in AnimalRepository.animals) {
        final name = texts[animal.name] as String;
        final size = fitNameFontSize(
          name,
          inkText(15).copyWith(height: 1.15),
          space,
        );
        expect(size, greaterThanOrEqualTo(11),
            reason: '$name (${file.path}) becomes too small to read');
      }
    }
  });

  testWidgets('the sound stops when the page is left', (tester) async {
    useScreen(tester, screens.first);
    await openGame(tester);
    await tester.pump(const Duration(milliseconds: 600));
    await finishSpeech();
    await tester.pump();
    await tester.pump();
    expect(audio.playing, hasLength(1));

    await leave(tester);
    expect(audio.playing, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no sound starts after leaving within the first moment',
      (tester) async {
    useScreen(tester, screens.first);
    await openGame(tester);
    await leave(tester);
    expect(audio.playing, isEmpty);
  });

  testWidgets('the sound stops when the app goes to the background',
      (tester) async {
    useScreen(tester, screens.first);
    final game = await openGame(tester);
    await tester.pump(const Duration(milliseconds: 600));
    await finishSpeech();
    await tester.pump();
    await tester.pump();
    expect(game.isPlaying, isTrue);

    changeAppState(tester, AppLifecycleState.paused);
    await tester.pump();
    expect(audio.playing, isEmpty);
    expect(game.isPlaying, isFalse);
    changeAppState(tester, AppLifecycleState.resumed);
    await leave(tester);
  });
}
