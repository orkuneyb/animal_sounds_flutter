import 'package:animal_sounds_flutter/nature/board_button.dart';
import 'package:animal_sounds_flutter/nature/fill_bar.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/note.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/question.dart';
import 'package:animal_sounds_flutter/nature/theme.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';
import 'look.dart';

/// The parts that all pages and windows are made of.
void main() {
  setUpAll(loadAppFonts);

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(360, 640),
    double textScale = 1,
    TextDirection direction = TextDirection.ltr,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: natureTheme(),
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: Directionality(textDirection: direction, child: page!),
      ),
      home: Scaffold(body: Center(child: child)),
    ));
  }

  /// A page with something to press that calls [open].
  Widget opener(void Function(BuildContext context) open) => Builder(
        builder: (context) => TextButton(
            onPressed: () => open(context), child: const Text('open')),
      );

  test('what is written can be read on what it is written on', () {
    for (final (letters, ground) in [
      (Tones.bark, KraftPaper.color),
      (KraftPaper.ink, KraftPaper.color),
      (Tones.bark, SheetPainter.color),
      (KraftPaper.ink, SheetPainter.color),
      (Tones.leafDark, SheetPainter.color),
      (Tones.berryDark, SheetPainter.color),
      (Tones.bark, Tones.heartwood),
      (Tones.carved, Tones.leafDark),
      (Tones.carved, Tones.berryDark),
      (Tones.carved, Tones.bark),
      (Colors.white, Tones.leafDark),
      (Colors.white, Tones.berryDark),
    ]) {
      expect(contrast(letters, ground), greaterThanOrEqualTo(4.5),
          reason: '$letters on $ground');
    }
  });

  test('carved letters can be read down from their upper edge', () {
    for (final wood in Wood.values) {
      // A sign leaves a quarter of its letters free above and below them.
      for (var down = .25; down <= .8; down += .05) {
        expect(contrast(Tones.carved, wood.at(down)), greaterThanOrEqualTo(4.5),
            reason: '${wood.name} at $down');
      }
    }
  });

  testWidgets('every window and every message is made of the same paper',
      (tester) async {
    final theme = natureTheme();
    expect(theme.dialogTheme.shape, isA<TornPaper>());
    expect(theme.dialogTheme.backgroundColor, SheetPainter.color);
    expect(theme.bottomSheetTheme.shape, isA<TornPaper>());
    expect(theme.bottomSheetTheme.backgroundColor, SheetPainter.color);
    expect(theme.timePickerTheme.shape, isA<TornPaper>());
    expect(theme.scaffoldBackgroundColor, KraftPaper.color);
    expect(
        contrast(theme.snackBarTheme.contentTextStyle!.color!,
            theme.snackBarTheme.backgroundColor!),
        greaterThanOrEqualTo(4.5));
  });

  for (final textScale in [1.0, 1.3]) {
    testWidgets('the buttons have room for a finger at $textScale',
        (tester) async {
      await show(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton(onPressed: () {}, child: const Text('A')),
            OutlinedButton(onPressed: () {}, child: const Text('B')),
            TextButton(onPressed: () {}, child: const Text('C')),
            BoardButton(label: 'D', size: 16, onTap: () {}),
          ],
        ),
        textScale: textScale,
      );
      for (final type in [FilledButton, OutlinedButton, TextButton, BoardButton]) {
        final size = tester.getSize(find.byType(type));
        expect(size.shortestSide, greaterThanOrEqualTo(48), reason: '$type');
      }
    });
  }

  testWidgets('a long word on a board button gets smaller and is not cut',
      (tester) async {
    var taps = 0;
    await show(
      tester,
      SizedBox(
        width: 200,
        child: BoardButton(
          label: 'Wöchentliche Herausforderungen starten',
          icon: Icons.play_arrow_rounded,
          onTap: () => taps++,
        ),
      ),
      textScale: 1.3,
    );
    expect(tester.takeException(), isNull);
    final board = tester.getRect(find.byType(BoardButton));
    final words = tester.getRect(find.byType(Text).last);
    expect(board.contains(words.topLeft), isTrue);
    expect(board.contains(words.bottomRight), isTrue);
    await tester.tap(find.byType(BoardButton));
    expect(taps, 1);
    expect(
      tester.getSemantics(find.byType(BoardButton)),
      isSemantics(
          label: 'Wöchentliche Herausforderungen starten',
          isButton: true,
          hasTapAction: true),
    );
  });

  testWidgets('a log button without a use cannot be pressed', (tester) async {
    await show(
      tester,
      const LogButton(
          size: 48, icon: Icons.undo_rounded, label: 'Undo', onTap: null),
    );
    await tester.tap(find.byType(LogButton));
    expect(
      tester.getSemantics(find.byType(LogButton)),
      isSemantics(label: 'Undo', isButton: true, hasEnabledState: true,
          isEnabled: false, hasTapAction: false),
    );
  });

  for (final direction in TextDirection.values) {
    testWidgets('a bar fills from where reading starts, $direction',
        (tester) async {
      await show(tester, const SizedBox(width: 200, child: FillBar(.25)),
          direction: direction);
      await tester.pumpAndSettle();
      final bar = tester.getRect(find.byType(FillBar));
      final filled = tester.getRect(find.byKey(FillBar.filled));
      expect(filled.width, moreOrLessEquals(bar.width / 4, epsilon: 1));
      direction == TextDirection.rtl
          ? expect(filled.right, moreOrLessEquals(bar.right, epsilon: .5))
          : expect(filled.left, moreOrLessEquals(bar.left, epsilon: .5));
    });
  }

  testWidgets('a bar never leaves its box', (tester) async {
    for (final value in [-1.0, 0.0, 3.0, double.nan]) {
      await show(tester, SizedBox(width: 200, child: FillBar(value)));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byKey(FillBar.filled)).width,
          inInclusiveRange(0, 200));
    }
  });

  for (final danger in [true, false]) {
    testWidgets('a question is answered, danger: $danger', (tester) async {
      final answers = <bool>[];
      await show(
        tester,
        opener((context) async => answers.add(await askOnPaper(context,
            title: 'Title', text: 'Text', no: 'No', yes: 'Yes', danger: danger))),
      );
      for (final (press, answer) in [('Yes', true), ('No', false)]) {
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        // What cannot be taken back is not the button that catches the eye.
        expect(find.widgetWithText(FilledButton, danger ? 'No' : 'Yes'),
            findsOneWidget);
        await tester.tap(find.text(press));
        await tester.pumpAndSettle();
        expect(answers.last, answer);
      }
      // A tap next to it is no answer.
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(answers.last, isFalse);
      expect(answers, hasLength(3));
    });
  }

  testWidgets('a question fits in a low window next to another app',
      (tester) async {
    final long = 'Dieser Text ist lang. ' * 12;
    await show(
      tester,
      opener((context) => askOnPaper(context,
          title: 'Alles löschen und neu anfangen?',
          text: long,
          no: 'Abbrechen',
          yes: 'Endgültig löschen',
          danger: true)),
      size: const Size(360, 260),
      textScale: 1.3,
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Endgültig löschen').hitTestable(), findsOneWidget);
    expect(find.text('Abbrechen').hitTestable(), findsOneWidget);
    // What does not fit is not cut away but scrolls.
    await tester.drag(
        find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(SingleChildScrollView)),
        const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text(long)).bottom,
        lessThan(tester.getRect(find.text('Abbrechen')).top));
  });

  testWidgets('a new message takes the place of the last one', (tester) async {
    var count = 0;
    await show(
      tester,
      opener((context) =>
          showNote(context, 'note ${++count}', icon: Icons.star_rounded)),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('note 1'), findsOneWidget);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('note 1'), findsNothing);
    expect(find.text('note 2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('the end of a paper page is not under the bar of the system',
      (tester) async {
    tester.view.padding =
        tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 48);
    await show(
      tester,
      PaperPage(
        title: 'Title',
        child: PaperScroll(children: [
          for (var i = 0; i < 30; i++) Text('row $i', style: inkText(20)),
        ]),
      ),
    );
    await tester.drag(find.byType(Scrollable), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('row 29')).bottom, lessThanOrEqualTo(592));
    expect(tester.getRect(find.text('Title')).top, greaterThanOrEqualTo(24));
  });

  testWidgets('a page can say what its way back does', (tester) async {
    var asked = 0;
    await show(
      tester,
      PaperPage(title: 'Title', onBack: () => asked++, child: const SizedBox()),
    );
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    expect(asked, 1);
  });
}
