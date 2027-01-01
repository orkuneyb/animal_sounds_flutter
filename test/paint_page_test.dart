import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/front/calling_picture.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/paint/pale_picture.dart';
import 'package:animal_sounds_flutter/paint/reveal_model.dart';
import 'package:animal_sounds_flutter/paint/reveal_painter.dart';
import 'package:animal_sounds_flutter/pages/coloring_page.dart';
import 'package:animal_sounds_flutter/pages/paint_choice_page.dart';
import 'package:animal_sounds_flutter/pages/paint_page.dart';
import 'package:animal_sounds_flutter/providers/coloring_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/stage/scene.dart';
import 'package:animal_sounds_flutter/stage/stage_parts.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'audio_fakes.dart';
import 'fakes/fake_ad_breaks.dart';
import 'layout_harness.dart';

/// The brush that brings out the colours of an animal.
void main() {
  group('what was uncovered', () {
    /// An animal that fills the middle half of its picture.
    RevealModel half() {
      const side = 96;
      final pixels = ByteData(side * side * 4);
      for (var y = 0; y < side; y++) {
        for (var x = side ~/ 4; x < side * 3 ~/ 4; x++) {
          pixels.setUint8((y * side + x) * 4 + 3, 255);
        }
      }
      return RevealModel()..learnFrom(pixels, side, side);
    }

    test('nothing at first, all of it after the brush was everywhere', () {
      final paint = half();
      expect(paint.share, 0);
      for (var y = 0.0; y <= 1; y += RevealModel.brush / 2) {
        paint.paint(Offset(.2, y), Offset(.8, y));
      }
      expect(paint.share, 1);
      paint.dispose();
    });

    test('paint beside the animal does not count', () {
      final paint = half()..paint(const Offset(.05, 0), const Offset(.05, 1));
      expect(paint.share, 0);
      paint.dispose();
    });

    test('a half is a half, and painting it twice changes nothing', () {
      final paint = half();
      for (var again = 0; again < 2; again++) {
        for (var y = 0.0; y <= .5 - RevealModel.brush / 2; y += .04) {
          paint.paint(Offset(.2, y), Offset(.8, y));
        }
      }
      expect(paint.share, closeTo(.5, .05));
      paint.dispose();
    });

    test('a long painting is kept as one picture', () {
      final paint = half();
      for (var i = 0; i < 5000; i++) {
        paint.paint(Offset((i % 97) / 97, .5), Offset((i % 97) / 97 + .01, .5));
        expect(paint.pieces.length, lessThan(48));
      }
      paint.lift();
      expect(paint.pieces, isEmpty);
      expect(paint.touched, isTrue);
      paint.restart();
      expect(paint.share, 0);
      expect(paint.touched, isFalse);
      paint.dispose();
    });
  });

  setUpAll(loadAppFonts);

  late FakeAudio audio;
  late FakeAdBreaks breaks;
  late Directory folder;
  setUp(() {
    audio = FakeAudio.install();
    breaks = FakeAdBreaks();
    folder = Directory.systemTemp.createTempSync('paintings_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => folder.path);
  });
  tearDown(() async {
    // A painting may still be on its way into its file.
    for (var i = 0; i < 40; i++) {
      try {
        return folder.deleteSync(recursive: true);
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  });

  final lion = AnimalRepository.animals.first;

  /// Lets the pictures and files come that lie outside the clock of the test.
  Future<void> outside(WidgetTester tester, {int times = 5}) async {
    for (var i = 0; i < times; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> open(WidgetTester tester, Widget page) async {
    await pumpPage(tester, page,
        language: 'tr-TR', width: 360, height: 720, breaks: breaks);
    await outside(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  final sheet = find.byWidgetPredicate((widget) =>
      widget is CustomPaint && widget.painter is RevealPainter);

  RevealModel paintOf(WidgetTester tester) =>
      (tester.widget<CustomPaint>(sheet).painter! as RevealPainter).model;

  /// Paints the lines from [from] to [to], shares of the height of the sheet.
  Future<void> paint(WidgetTester tester, double from, double to) async {
    final place = tester.getRect(sheet);
    for (var y = from; y < to; y += .07) {
      if (sheet.evaluate().isEmpty) return;
      final wide = tester.view.physicalSize.width / tester.view.devicePixelRatio;
      await tester.dragFrom(Offset(20, place.top + place.height * y),
          Offset(wide - 40, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  List<File> files() => folder
      .listSync(recursive: true)
      .whereType<File>()
      .toList();

  final next = find.byIcon(Icons.arrow_forward_rounded);

  testWidgets('there is nothing to choose and nothing to save', (tester) async {
    await open(tester, PaintPage(animal: lion));
    for (final icon in [
      Icons.save_alt_rounded, Icons.undo_rounded, //
      Icons.delete_outline_rounded, Icons.auto_fix_high_rounded,
    ]) {
      expect(find.byIcon(icon), findsNothing);
    }
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
    await close(tester);
  });

  testWidgets('once most of it is open the rest opens, the animal calls and '
      'the painting is kept once', (tester) async {
    await open(tester, PaintPage(animal: lion));
    await paint(tester, 0, .45);
    expect(paintOf(tester).share, inExclusiveRange(.1, RevealModel.enough));
    expect(breaks.paintings, 0);
    expect(audio.started, isEmpty);
    expect(next, findsNothing);

    await paint(tester, .4, 1);
    expect(breaks.paintings, 1);
    await tester.pump(const Duration(seconds: 1));
    await outside(tester, times: 12);
    expect(audio.started, ['lion.mp3']);
    await tester.pump(const Duration(seconds: 1));
    expect(next, findsOneWidget);
    final gallery =
        tester.element(find.byType(PaintPage)).read<ColoringProvider>();
    // A busy computer writes the file more slowly than the page goes on.
    for (var i = 0; i < 200 && gallery.paintedAnimals.isEmpty; i++) {
      await outside(tester, times: 1);
    }
    expect(gallery.paintedAnimals, {'lion'});
    expect(files(), hasLength(1));
    expect(files().single.path, matches(r'painting_lion_\d+\.png$'));

    // The lion stands in the savanna, on the page and in the gallery.
    expect(tester.widget<Backdrop>(find.byType(Backdrop)).scene, Scene.savanna);
    await tester.runAsync(() async {
      final codec =
          await ui.instantiateImageCodec(files().single.readAsBytesSync());
      final kept = (await codec.getNextFrame()).image;
      final pixels = (await kept.toByteData())!;
      for (final (x, y) in const [(4, 4), (470, 4), (4, 570), (470, 570)]) {
        final at = (y * kept.width + x) * 4;
        expect(
            [for (var i = 0; i < 3; i++) pixels.getUint8(at + i)]
                .every((channel) => channel > 250),
            isFalse,
            reason: 'white paper at $x, $y');
      }
      kept.dispose();
    });

    // More paint on a finished animal is not another painting.
    await tester.dragFrom(const Offset(40, 300), const Offset(250, 0));
    await outside(tester);
    expect(files(), hasLength(1));
    expect(breaks.offered, 0, reason: 'no break before the child goes on');
    await close(tester);
  });

  testWidgets('the large button leads to the next animal without a painting',
      (tester) async {
    await open(tester, PaintPage(animal: lion));
    await paint(tester, 0, 1);
    await tester.pump(const Duration(seconds: 1));
    await outside(tester, times: 12);
    await tester.pump(const Duration(seconds: 1));
    // It pops up.
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getSize(find.ancestor(of: next, matching: find.byType(SizedBox)).first)
        .shortestSide, greaterThanOrEqualTo(96));
    await tester.tap(next);
    await outside(tester);
    expect(breaks.offered, 1);
    expect(next, findsNothing);
    expect(paintOf(tester).touched, isFalse);
    // The elephant follows the lion among the best known.
    expect(find.bySemanticsLabel('elephant'.tr()), findsOneWidget);
    await close(tester);
  });

  testWidgets('the large button waits for a hand that still paints',
      (tester) async {
    await open(tester, PaintPage(animal: lion));
    await paint(tester, 0, 1);
    await tester.pump(const Duration(seconds: 1));
    // The child goes on scribbling over the finished animal.
    for (var i = 0; i < 12; i++) {
      await tester.dragFrom(const Offset(60, 620), const Offset(240, 10));
      await outside(tester, times: 2);
      await tester.pump(const Duration(milliseconds: 300));
      expect(next, findsNothing);
    }
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(next, findsOneWidget);
    await close(tester);
  });

  testWidgets('the same animal painted again is not kept twice',
      (tester) async {
    await open(tester, PaintPage(animal: lion));
    for (var again = 0; again < 2; again++) {
      await paint(tester, 0, 1);
      await tester.pump(const Duration(seconds: 1));
      await outside(tester, times: 12);
      await tester.pump(const Duration(seconds: 2));
      expect(files(), hasLength(1));
      await tester.tap(find.byIcon(Icons.refresh_rounded));
      await tester.pump();
    }
    expect(breaks.paintings, 2);
    await close(tester);
  });

  testWidgets('a painting of an earlier day is known, without the gallery',
      (tester) async {
    for (var day = 0; day < 2; day++) {
      await open(tester, PaintPage(animal: lion));
      await paint(tester, 0, 1);
      await tester.pump(const Duration(seconds: 1));
      await outside(tester, times: 14);
      await tester.pump(const Duration(seconds: 2));
      expect(files(), hasLength(1), reason: 'day $day');
      await close(tester);
    }

    // The page also knows which animals are done: the elephant comes next,
    // but not if it was painted before.
    File('${folder.path}/paintings/painting_elephant_5.png')
        .writeAsBytesSync([1]);
    await open(tester, PaintPage(animal: lion));
    await paint(tester, 0, 1);
    await tester.pump(const Duration(seconds: 1));
    await outside(tester, times: 14);
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(next);
    await outside(tester);
    expect(find.bySemanticsLabel('elephant'.tr()), findsNothing);
    await close(tester);
  });

  testWidgets('leaving while the finished animal begins to call is no error',
      (tester) async {
    await open(tester, PaintPage(animal: lion));
    audio.slowLoad = Completer();
    await paint(tester, 0, 1);
    await tester.pump(const Duration(seconds: 1));
    await outside(tester);
    await tester.pumpWidget(const SizedBox());
    audio.slowLoad!.complete();
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('starting again covers the animal, and nothing is kept',
      (tester) async {
    await open(tester, PaintPage(animal: lion));
    await paint(tester, 0, .4);
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pump();
    expect(paintOf(tester).touched, isFalse);
    await outside(tester);
    expect(files(), isEmpty);
    await close(tester);
  });

  testWidgets('the pale animal, its colours and the finished one lie on each '
      'other on every screen', (tester) async {
    for (final screen in const [
      Size(360, 640), Size(411, 915), Size(800, 1280), Size(1280, 800), //
    ]) {
      await pumpPage(tester, PaintPage(animal: lion),
          language: 'tr-TR',
          width: screen.width,
          height: screen.height,
          breaks: breaks);
      await outside(tester);
      final colours = tester.getRect(sheet);
      expect(tester.getRect(find.byType(PalePicture)), colours,
          reason: 'pale, $screen');
      await paint(tester, 0, 1);
      await tester.pump(const Duration(seconds: 1));
      await outside(tester);
      await tester.pump(const Duration(seconds: 3));
      final picture = find.descendant(
          of: find.byType(CallingPicture), matching: find.byType(RawImage));
      expect(tester.widget<RawImage>(picture).fit, BoxFit.fill);
      expect(tester.getSize(picture).width,
          moreOrLessEquals(colours.width, epsilon: .01),
          reason: 'finished, $screen');
      await close(tester);
    }
  });

  testWidgets('two fingers paint at once', (tester) async {
    await open(tester, PaintPage(animal: lion));
    final place = tester.getRect(sheet);
    final one = await tester.startGesture(place.center, pointer: 5);
    final before = paintOf(tester).share;
    final two = await tester.startGesture(
        place.center + const Offset(0, 90), pointer: 6);
    expect(paintOf(tester).share, greaterThan(before));
    final both = paintOf(tester).share;
    await one.moveBy(const Offset(-60, 0));
    final left = paintOf(tester).share;
    expect(left, greaterThan(both));
    await two.moveBy(const Offset(60, 0));
    expect(paintOf(tester).share, greaterThan(left));
    await one.up();
    await two.up();
    await close(tester);
  });

  testWidgets('the rainbow pencil opens the free painting', (tester) async {
    await open(tester, PaintPage(animal: lion));
    await tester.tap(find.byIcon(Icons.edit_rounded));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<ColoringPage>(find.byType(ColoringPage)).animal, lion);
    await close(tester);
  });

  testWidgets('a painted animal has its colours on the page to choose from',
      (tester) async {
    // One of a version before 1.7, one of today.
    for (final name in ['painting_seaturtle_1.png', 'painting_dog_2.png']) {
      File('${folder.path}/paintings/$name')
        ..createSync(recursive: true)
        ..writeAsBytesSync(File('android/app/src/main/res/mipmap-mdpi/ic_launcher.png')
            .readAsBytesSync());
    }
    await open(tester, const PaintChoicePage());
    await outside(tester);
    final gallery =
        tester.element(find.byType(PaintChoicePage)).read<ColoringProvider>();
    expect(gallery.paintedAnimals, {'sea_turtle', 'dog'});
    bool pale(String name) => find
        .descendant(
          of: find.bySemanticsLabel(RegExp('^${name.tr()},')),
          matching: find.byType(PalePicture),
        )
        .evaluate()
        .isNotEmpty;
    expect(pale('dog'), isFalse);
    expect(pale('cat'), isTrue);
    await close(tester);
  });

  testWidgets('every animal can be painted to its end', (tester) async {
    // An animal with thin parts must not be harder than a round one.
    for (final name in ['snake', 'dragonfly', 'flamingo', 'seahorse', 'ant']) {
      final Animal animal =
          AnimalRepository.animals.firstWhere((a) => a.name == name);
      await open(tester, PaintPage(animal: animal));
      await paint(tester, 0, 1);
      expect(breaks.paintings, greaterThan(0), reason: name);
      breaks.paintings = 0;
      await tester.pump(const Duration(seconds: 1));
      await outside(tester, times: 8);
      await close(tester);
    }
  });
}
