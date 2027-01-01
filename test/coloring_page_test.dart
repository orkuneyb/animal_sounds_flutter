import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/pages/coloring_page.dart';
import 'package:animal_sounds_flutter/providers/coloring_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'layout_harness.dart';

/// A start page with a button that opens the coloring page, so that leaving
/// it can be seen.
class _Start extends StatelessWidget {
  const _Start();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ColoringPage(animal: AnimalRepository.animals.first),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      );
}

void main() {
  late Directory folder;

  setUpAll(loadAppFonts);

  setUp(() {
    folder = Directory.systemTemp.createTempSync('paintings');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => folder.path,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'), null);
    folder.deleteSync(recursive: true);
  });

  Future<void> openPage(WidgetTester tester,
      {String language = 'en-US', double width = 360, double textScale = 1}) async {
    await pumpPage(tester, const _Start(),
        language: language, width: width, textScale: textScale);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(ColoringPage), findsOneWidget);
  }

  final canvas = find.descendant(
    of: find.byType(ColoringPage),
    matching: find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.size == Size.infinite),
  );

  /// The top corner of the page, which the faint animal never reaches.
  Offset corner(WidgetTester tester) =>
      tester.getTopLeft(canvas) + const Offset(60, 30);

  Future<void> stroke(WidgetTester tester, Offset from) async {
    final gesture = await tester.startGesture(from);
    for (var i = 0; i < 6; i++) {
      await gesture.moveBy(const Offset(15, 0));
    }
    await gesture.up();
    await tester.pump();
  }

  Finder tool(String key) => find.byTooltip(key.tr());

  Future<void> tapTool(WidgetTester tester, String key) async {
    await tester.tap(tool(key));
    await tester.pumpAndSettle();
  }

  /// The colour of the page at [at], as it would be saved.
  Future<Color> pixel(WidgetTester tester, Offset at) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find
        .ancestor(of: canvas, matching: find.byType(RepaintBoundary))
        .first);
    final point = boundary.globalToLocal(at);
    return (await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data =
          (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
      final offset = (point.dy.round() * image.width + point.dx.round()) * 4;
      image.dispose();
      return Color.fromARGB(data.getUint8(offset + 3), data.getUint8(offset),
          data.getUint8(offset + 1), data.getUint8(offset + 2));
    }))!;
  }

  Future<void> save(WidgetTester tester) async {
    // Writing the picture needs real time.
    await tester.runAsync(() async {
      await tester.tap(tool('save_painting'));
      final provider = tester
          .element(find.byType(ColoringPage))
          .read<ColoringProvider>();
      for (var i = 0; i < 100 && provider.savedPaintings.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pumpAndSettle();
  }

  /// Saves, and waits for the words of [key]; a busy computer takes its time.
  Future<void> saveUntilToldOf(WidgetTester tester, String key) async {
    await tester.runAsync(() => tester.tap(tool('save_painting')));
    for (var i = 0; i < 200 && find.text(key.tr()).evaluate().isEmpty; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> systemBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  final question = find.byType(Dialog);
  final page = find.byType(ColoringPage);

  group('the eraser', () {
    testWidgets('takes the paint away and leaves the white page',
        (tester) async {
      await openPage(tester);
      final from = corner(tester);
      final middle = from + const Offset(45, 0);

      await stroke(tester, from);
      expect(await pixel(tester, middle), isSameColorAs(Colors.red));

      await tapTool(tester, 'eraser');
      await stroke(tester, from);
      expect(await pixel(tester, middle), isSameColorAs(Colors.white));
    });

    testWidgets('leaves the white page while it is still moving',
        (tester) async {
      await openPage(tester);
      final from = corner(tester);
      await tapTool(tester, 'eraser');

      final gesture = await tester.startGesture(from);
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(15, 0));
      }
      await tester.pump();
      expect(await pixel(tester, from + const Offset(45, 0)),
          isSameColorAs(Colors.white));
      await gesture.up();
      await tester.pump();
    });

    testWidgets('on an empty page leaves it white', (tester) async {
      await openPage(tester);
      final from = corner(tester);
      await tapTool(tester, 'eraser');
      await stroke(tester, from);
      expect(await pixel(tester, from + const Offset(45, 0)),
          isSameColorAs(Colors.white));
    });
  });

  group('going back', () {
    for (final (name, back) in [
      ('the back button', (WidgetTester t) => tapTool(t, 'back')),
      ('the system back gesture', systemBack),
    ]) {
      testWidgets('$name leaves an empty page at once', (tester) async {
        await openPage(tester);
        await back(tester);
        expect(question, findsNothing);
        expect(page, findsNothing);
      });

      testWidgets('$name asks before a picture is lost', (tester) async {
        await openPage(tester);
        await stroke(tester, corner(tester));

        await back(tester);
        expect(question, findsOneWidget);
        expect(page, findsOneWidget);

        await tester.tap(find.text('keep_painting'.tr()));
        await tester.pumpAndSettle();
        expect(question, findsNothing);
        expect(page, findsOneWidget);

        await back(tester);
        await tester.tap(find.text('leave_painting'.tr()));
        await tester.pumpAndSettle();
        expect(page, findsNothing);
      });
    }

    testWidgets('a double tap on the brush does not leave the page',
        (tester) async {
      await openPage(tester);
      await stroke(tester, corner(tester));
      await systemBack(tester);

      final brush = tester.getCenter(find.byKey(const ValueKey('keep_painting')));
      await tester.tapAt(brush);
      await tester.pump(const Duration(milliseconds: 20));
      await tester.tapAt(brush);
      await tester.pumpAndSettle();
      expect(page, findsOneWidget);
    });

    testWidgets('does not ask when only the eraser was used', (tester) async {
      await openPage(tester);
      await tapTool(tester, 'eraser');
      await stroke(tester, corner(tester));

      await systemBack(tester);
      expect(question, findsNothing);
      expect(page, findsNothing);
    });

    testWidgets('does not ask once the picture is saved', (tester) async {
      await openPage(tester);
      await stroke(tester, corner(tester));
      await save(tester);
      expect(folder.listSync(recursive: true).whereType<File>(), hasLength(1));

      await systemBack(tester);
      expect(question, findsNothing);
      expect(page, findsNothing);
    });

    testWidgets('asks again if painting went on after saving', (tester) async {
      await openPage(tester);
      await stroke(tester, corner(tester));
      await save(tester);
      await stroke(tester, corner(tester) + const Offset(0, 40));

      await systemBack(tester);
      expect(question, findsOneWidget);
    });

    testWidgets('does not ask when everything was undone', (tester) async {
      await openPage(tester);
      await stroke(tester, corner(tester));
      await tapTool(tester, 'undo');

      await systemBack(tester);
      expect(question, findsNothing);
      expect(page, findsNothing);
    });
  });

  group('the colours and the brushes', () {
    /// A round dab of paint; those of the palette come last.
    Finder dab(Color color) => find.byWidgetPredicate((widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).shape == BoxShape.circle &&
        (widget.decoration as BoxDecoration).color?.toARGB32() ==
            color.toARGB32());

    testWidgets('paint with what was chosen', (tester) async {
      await openPage(tester);
      await tester.tap(dab(Colors.blue).last);
      await tester.pumpAndSettle();
      final brushes = dab(Colors.blue);
      expect(brushes, findsNWidgets(4), reason: 'three brushes and the paint');

      final from = corner(tester), line = from + const Offset(45, 0);
      await stroke(tester, from);
      expect(await pixel(tester, line), isSameColorAs(Colors.blue));
      expect(await pixel(tester, line + const Offset(0, 6)),
          isSameColorAs(Colors.white));

      await tester.tap(brushes.at(2));
      await tester.pumpAndSettle();
      await stroke(tester, from + const Offset(0, 40));
      expect(await pixel(tester, line + const Offset(0, 46)),
          isSameColorAs(Colors.blue));
    });

    testWidgets('a colour puts the eraser away', (tester) async {
      await openPage(tester);
      await tapTool(tester, 'eraser');
      await tester.tap(dab(Colors.orange).last);
      await tester.pumpAndSettle();
      final from = corner(tester);
      await stroke(tester, from);
      expect(await pixel(tester, from + const Offset(45, 0)),
          isSameColorAs(Colors.orange));
    });
  });

  test('no two tools have the same name', () {
    for (final language in languages) {
      final words = jsonDecode(
              File('assets/translations/$language.json').readAsStringSync())
          as Map<String, dynamic>;
      const tools = [
        'back', 'undo', 'clear_all', 'save_painting', 'eraser', 'brush', //
      ];
      expect({for (final tool in tools) words[tool]}, hasLength(tools.length),
          reason: language);
    }
  });

  testWidgets('everything is wiped away only after a question',
      (tester) async {
    await openPage(tester);
    final from = corner(tester), middle = from + const Offset(45, 0);
    await stroke(tester, from);

    await tapTool(tester, 'clear_all');
    await tester.tap(find.text('cancel'.tr()));
    await tester.pumpAndSettle();
    expect(await pixel(tester, middle), isSameColorAs(Colors.red));

    await tapTool(tester, 'clear_all');
    await tester.tap(find.text('clear'.tr()));
    await tester.pumpAndSettle();
    expect(await pixel(tester, middle), isSameColorAs(Colors.white));
  });

  testWidgets('says so when the picture cannot be saved', (tester) async {
    // A file where the folder should be: nothing can be written, as on a
    // phone without room.
    File('${folder.path}/paintings').writeAsStringSync('');
    await openPage(tester);
    await stroke(tester, corner(tester));
    await saveUntilToldOf(tester, 'painting_save_error');
    expect(find.text('painting_save_error'.tr()), findsOneWidget);
    expect(find.text('painting_saved'.tr()), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  test('a painting that was cut off while it was written is not shown',
      () async {
    final paintings = Directory('${folder.path}/paintings')..createSync();
    File('${paintings.path}/painting_lion_1.png.part').writeAsBytesSync([1]);
    final gallery = ColoringProvider();
    await gallery.loadSavedPaintings();
    expect(gallery.savedPaintings, isEmpty);

    final path = await gallery.savePainting(Uint8List.fromList([1, 2]), 'lion');
    expect(path, endsWith('.png'));
    expect(File(path!).readAsBytesSync(), [1, 2]);
    await gallery.loadSavedPaintings();
    expect(gallery.savedPaintings, hasLength(1));
  });

  testWidgets('says that the picture is saved', (tester) async {
    await openPage(tester);
    await stroke(tester, corner(tester));
    await saveUntilToldOf(tester, 'painting_saved');
    expect(find.text('painting_saved'.tr()), findsOneWidget);
    for (var i = 0; i < 34; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('painting_saved'.tr()), findsOneWidget,
        reason: 'long enough to be read');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('painting_saved'.tr()), findsNothing);
  });

  for (final language in languages) {
    testWidgets('the question fits in $language', (tester) async {
      await openPage(tester, language: language, width: 320, textScale: 1.3);
      await stroke(tester, corner(tester));
      await systemBack(tester);
      expect(question, findsOneWidget);
      expect(tester.takeException(), isNull);
      for (final key in ['keep_painting', 'leave_painting']) {
        expect(key.tr(), isNot(key));
        expect(tester.getSize(find.byKey(ValueKey(key))).shortestSide,
            greaterThanOrEqualTo(72));
      }
    });
  }
}
