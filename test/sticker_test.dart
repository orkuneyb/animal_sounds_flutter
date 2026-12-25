import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/album/sticker.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every picture of an animal is this square, a red one on nothing.
class _Pictures extends CachingAssetBundle {
  _Pictures(this.png);

  final ByteData png;

  @override
  Future<ByteData> load(String key) =>
      key.endsWith('.webp') ? Future.value(png) : rootBundle.load(key);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final lion =
      AnimalRepository.animals.firstWhere((animal) => animal.name == 'lion');
  const red = Color(0xFFFF0000);

  Future<ui.Image> square() {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(
        const Rect.fromLTWH(20, 20, 60, 60), Paint()..color = red);
    return recorder.endRecording().toImage(100, 100);
  }

  /// The colours of [image], and how many pixels each has.
  Future<Map<Color, int>> coloursOf(ui.Image image) async {
    final bytes = (await image.toByteData())!;
    final colours = <Color, int>{};
    for (var i = 0; i < bytes.lengthInBytes; i += 4) {
      final rgba = bytes.getUint32(i);
      final colour = Color((rgba & 0xFF) << 24 | rgba >> 8);
      colours[colour] = (colours[colour] ?? 0) + 1;
    }
    return colours;
  }

  Future<Map<Color, int>> draw({required bool found}) async =>
      coloursOf(drawSticker(await square(), lion, const Size(60, 60),
          found: found, pixels: 2));

  test('a found animal has its own colours and a white rim', () async {
    final colours = await draw(found: true);
    expect(colours[red], greaterThan(1000));
    expect(colours[Colors.white], greaterThan(200));
  });

  test('a missing animal does not give away its colours', () async {
    final colours = await draw(found: false);
    expect(colours.keys.where((colour) => colour.r > .9 && colour.g < .4),
        isEmpty);
    expect(colours[red], isNull);
    expect(colours[Colors.white], isNull);
    // Something is there to be found.
    expect(colours.length, greaterThan(2));
  });

  group('on the page', () {
    late _Pictures pictures;
    setUpAll(() async => pictures = _Pictures(
        (await (await square()).toByteData(format: ui.ImageByteFormat.png))!));
    setUp(() => imageCache.clear());

    Future<void> show(WidgetTester tester,
        {required bool found,
        double side = 60,
        Animal? animal,
        bool still = false}) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: still),
            child: DefaultAssetBundle(
              bundle: pictures,
              child: Center(
                child: SizedBox.square(
                  dimension: side,
                  child: Sticker(animal: animal ?? lion, found: found),
                ),
              ),
            ),
          ),
        ));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
    }

    ui.Image imageOn(WidgetTester tester) =>
        tester.widget<RawImage>(find.byType(RawImage)).image!;

    double scaleOn(WidgetTester tester) => tester
        .widget<ScaleTransition>(find.descendant(
            of: find.byType(Sticker), matching: find.byType(ScaleTransition)))
        .scale
        .value;

    testWidgets('it is drawn as sharp as the screen, also after a turn',
        (tester) async {
      await show(tester, found: true);
      expect(imageOn(tester).width, 60);
      await show(tester, found: true, side: 90);
      expect(imageOn(tester).width, 90);
    });

    testWidgets('one that is found now gets stuck on', (tester) async {
      await show(tester, found: false);
      expect(scaleOn(tester), 1);
      final outline = imageOn(tester);
      await show(tester, found: true);
      expect(imageOn(tester), isNot(same(outline)));
      expect(outline.debugDisposed, isTrue);
      // It starts large, in the frame after the one that brings it.
      expect(scaleOn(tester), greaterThan(1.2));
      await tester.pumpAndSettle();
      expect(scaleOn(tester), 1);
    });

    testWidgets('one that was found before does not move', (tester) async {
      await show(tester, found: true);
      expect(scaleOn(tester), 1);
      await show(tester, found: true);
      expect(scaleOn(tester), 1);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('nothing moves for a child who does not want that',
        (tester) async {
      await show(tester, found: false, still: true);
      await show(tester, found: true, still: true);
      expect(scaleOn(tester), 1);
    });

    testWidgets('it does not hold on to the picture it was made from',
        (tester) async {
      await show(tester, found: true);
      expect(imageCache.liveImageCount, 0);
      // Now the picture is known and there at once.
      await tester.pumpWidget(const SizedBox());
      await show(tester, found: true);
      expect(imageOn(tester).width, 60);
      expect(imageCache.liveImageCount, 0);
    });

    testWidgets('its picture is let go with the page', (tester) async {
      await show(tester, found: true);
      final image = imageOn(tester);
      await tester.pumpWidget(const SizedBox());
      expect(image.debugDisposed, isTrue);
    });
  });
}
