import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';
import 'parent_gate_helper.dart';

/// The parent gate must be answered or left, so its buttons have to be on the
/// screen in every language, also with large text on a small phone.
void main() {
  setUpAll(loadAppFonts);

  /// The question and everything to tap are inside the window, and the buttons
  /// can be tapped.
  void expectButtons(WidgetTester tester, String where) {
    final window = tester.getRect(find
        .descendant(of: find.byType(Dialog), matching: find.byType(Material))
        .first);
    final answers = find.descendant(
        of: find.byType(Dialog), matching: find.byType(OutlinedButton));
    final cancel = find.widgetWithText(TextButton, 'cancel'.tr());
    expect(answers.hitTestable(), findsNWidgets(4), reason: where);
    expect(cancel.hitTestable(), findsOneWidget, reason: where);
    final question = tester.getRect(find.textContaining('= ?'));
    expect(question.top, greaterThanOrEqualTo(window.top), reason: where);
    expect(question.bottom, lessThanOrEqualTo(window.bottom), reason: where);
    for (final button in [
      cancel,
      for (var i = 0; i < 4; i++) answers.at(i),
    ]) {
      final box = tester.getRect(button);
      expect(window.contains(box.topLeft), isTrue, reason: '$where: $box');
      expect(box.bottom, lessThanOrEqualTo(window.bottom), reason: where);
      final text = tester.renderObject<RenderParagraph>(
          find.descendant(of: button, matching: find.byType(RichText)));
      expect(text.size.height,
          greaterThanOrEqualTo(text.getMinIntrinsicHeight(text.size.width)),
          reason: '$where: the text of a button is cut');
      expect(box.height, greaterThan(47.9), reason: where);
    }
  }

  /// As [expectButtons], and what is said during the wait can be read too.
  void expectWait(WidgetTester tester, String left, String where) {
    expectButtons(tester, where);
    final window = tester.getRect(find
        .descendant(of: find.byType(Dialog), matching: find.byType(Material))
        .first);
    final question = tester.getRect(find.textContaining('= ?'));
    final answers = tester.getRect(find.byType(OutlinedButton).first);
    for (final text in [left, 'parent_gate_wrong'.tr()]) {
      expect(find.text(text).hitTestable(), findsOneWidget, reason: where);
      final box = tester.getRect(find.text(text));
      expect(box.top, greaterThanOrEqualTo(question.bottom), reason: where);
      expect(box.bottom, lessThanOrEqualTo(answers.top), reason: where);
      expect(box.left, greaterThanOrEqualTo(window.left), reason: where);
      expect(box.right, lessThanOrEqualTo(window.right), reason: where);
    }
    expect(tester.takeException(), isNull, reason: where);
  }

  for (final language in languages) {
    testWidgets('the buttons of the parent gate are visible in $language',
        (tester) async {
      for (final width in phoneWidths) {
        for (final scale in [1.0, 1.3, 1.5, 2.0]) {
          final where = '$width px, ${scale}x';
          resetParentGateWait();
          // 640 px less the 24 px of the status bar.
          await pumpPage(tester, const Scaffold(),
              language: language,
              width: width,
              height: 616,
              systemBar: 48,
              textScale: scale);
          ParentGateWidget.showAsDialog(tester.element(find.byType(Scaffold)));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expectButtons(tester, where);

          await tester.tap(find.widgetWithText(
              OutlinedButton, '${wrongParentGateAnswer(tester)}'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expectWait(tester, '0:10', '$where, after a wrong answer');

          // The next question comes while the answers are still closed.
          await tester.pump(const Duration(milliseconds: 900));
          expectWait(tester, '0:09', '$where, during the wait');
          await tester.pump(const Duration(seconds: 9));
          expectButtons(tester, '$where, after the wait');
        }
      }
    });
  }
}
