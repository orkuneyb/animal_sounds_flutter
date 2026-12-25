import 'package:animal_sounds_flutter/utils/colors/colors.dart';
import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';
import 'parent_gate_helper.dart';

/// A wrong answer closes the answers of the parent gate for a while.
void main() {
  setUpAll(loadAppFonts);
  setUp(resetParentGateWait);

  /// What the gate that was opened last has given back: null while it is open.
  bool? passed;

  Future<void> openGate(WidgetTester tester) async {
    passed = null;
    ParentGateWidget.showAsDialog(
      tester.element(find.byType(Scaffold)),
    ).then((value) => passed = value);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> start(WidgetTester tester) async {
    await pumpPage(tester, const Scaffold(), language: 'tr-TR', width: 360);
    await openGate(tester);
  }

  Finder answer(int value) => find.widgetWithText(OutlinedButton, '$value');

  Future<void> tapWrong(WidgetTester tester) async {
    await tester.tap(answer(wrongParentGateAnswer(tester)));
    await tester.pump();
  }

  Future<void> tapRight(WidgetTester tester) async {
    await tester.tap(answer(parentGateAnswer(tester)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  List<OutlinedButton> buttons(WidgetTester tester) =>
      tester.widgetList<OutlinedButton>(find.byType(OutlinedButton)).toList();

  void expectWaiting(WidgetTester tester, String left) {
    expect(find.text(left), findsOneWidget);
    expect(find.text('parent_gate_wrong'.tr()), findsOneWidget);
    expect(buttons(tester).map((button) => button.enabled), [
      false,
      false,
      false,
      false,
    ]);
  }

  void expectOpen(WidgetTester tester) {
    expect(find.textContaining(RegExp(r'^\d:\d\d$')), findsNothing);
    expect(find.text('parent_gate_wrong'.tr()), findsNothing);
    expect(buttons(tester).map((button) => button.enabled), [
      true,
      true,
      true,
      true,
    ]);
  }

  testWidgets('a right answer passes the gate', (tester) async {
    await start(tester);
    expectOpen(tester);
    await tapRight(tester);
    expect(passed, isTrue);
    expect(find.byType(ParentGateWidget), findsNothing);
  });

  testWidgets('a right answer does not count while the question shakes', (
    tester,
  ) async {
    await start(tester);
    final right = parentGateAnswer(tester);
    await tapWrong(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(parentGateAnswer(tester), right);
    await tapRight(tester);
    expect(passed, isNull);
  });

  testWidgets('a second finger does not count in the same moment', (
    tester,
  ) async {
    await start(tester);
    final wrong = tester.getCenter(answer(wrongParentGateAnswer(tester)));
    final right = tester.getCenter(answer(parentGateAnswer(tester)));
    final first = await tester.startGesture(wrong, pointer: 1);
    final second = await tester.startGesture(right, pointer: 2);
    await first.up();
    await second.up();
    await tester.pump(const Duration(milliseconds: 400));
    expect(passed, isNull);
    expect(find.byType(ParentGateWidget), findsOneWidget);
  });

  testWidgets('no answer counts for 10 seconds after the first wrong one', (
    tester,
  ) async {
    await start(tester);
    await tapWrong(tester);
    expectWaiting(tester, '0:10');
    await tester.pump(const Duration(milliseconds: 1000));
    expectWaiting(tester, '0:09');
    await tapRight(tester); // Takes 400 ms.
    expect(passed, isNull);
    await tester.pump(const Duration(milliseconds: 8500));
    expectWaiting(tester, '0:01');
    await tester.pump(const Duration(milliseconds: 100));
    expectOpen(tester);
    await tapRight(tester);
    expect(passed, isTrue);
  });

  testWidgets('it is 30 seconds after the second and the third wrong answer', (
    tester,
  ) async {
    await start(tester);
    await tapWrong(tester);
    await tester.pump(const Duration(seconds: 10));
    for (var i = 0; i < 2; i++) {
      expectOpen(tester);
      await tapWrong(tester);
      expectWaiting(tester, '0:30');
      await tester.pump(const Duration(milliseconds: 29900));
      expectWaiting(tester, '0:01');
      await tester.pump(const Duration(milliseconds: 100));
    }
    expectOpen(tester);
  });

  testWidgets('a right answer makes the next wait short again', (tester) async {
    await start(tester);
    await tapWrong(tester);
    await tester.pump(const Duration(seconds: 10));
    await tapWrong(tester);
    await tester.pump(const Duration(seconds: 30));
    await tapRight(tester);
    expect(passed, isTrue);

    await openGate(tester);
    expectOpen(tester);
    await tapWrong(tester);
    expectWaiting(tester, '0:10');
  });

  testWidgets('the wait goes on when the gate is closed and opened again', (
    tester,
  ) async {
    await start(tester);
    await tapWrong(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('cancel'.tr()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(passed, isFalse);
    expect(find.byType(ParentGateWidget), findsNothing);

    await openGate(tester); // 2 seconds after the wrong answer.
    expectWaiting(tester, '0:08');
    await tapRight(tester);
    expect(passed, isNull);
    await tester.pump(const Duration(milliseconds: 7600));
    expectOpen(tester);
    await tapRight(tester);
    expect(passed, isTrue);
  });

  testWidgets('a gate in another place waits too', (tester) async {
    await start(tester);
    await tapWrong(tester);
    await tester.tap(find.text('cancel'.tr()));
    await tester.pump(const Duration(seconds: 1));
    ParentGateWidget.showAsBottomSheet(tester.element(find.byType(Scaffold)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expectWaiting(tester, '0:08');
  });

  testWidgets('the back key closes the gate during the wait', (tester) async {
    await start(tester);
    await tapWrong(tester);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(passed, isFalse);
    expect(find.byType(ParentGateWidget), findsNothing);
  });

  testWidgets('the answers are pale and closed for a screen reader', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    Color? color(int i) => tester
        .renderObject<RenderParagraph>(
          find.descendant(
            of: find.byType(OutlinedButton).at(i),
            matching: find.byType(RichText),
          ),
        )
        .text
        .style
        ?.color;
    await start(tester);
    for (var i = 0; i < 4; i++) {
      expect(color(i), AppColors.onSurface);
      expect(
        tester.getSemantics(find.byType(OutlinedButton).at(i)),
        isSemantics(isButton: true, isEnabled: true, hasTapAction: true),
      );
    }
    await tapWrong(tester);
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 4; i++) {
      expect(color(i)!.a, lessThan(0.5));
      expect(
        tester.getSemantics(find.byType(OutlinedButton).at(i)),
        isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
      );
    }
    expect(
      tester.getSemantics(find.widgetWithText(TextButton, 'cancel'.tr())),
      isSemantics(isEnabled: true, hasTapAction: true),
    );
    semantics.dispose();
  });
}
