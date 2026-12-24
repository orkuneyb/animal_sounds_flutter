import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The answer to the question the open parent gate asks.
int _parentGateAnswer(WidgetTester tester) {
  final question = tester
      .widgetList<Text>(find.descendant(
        of: find.byType(ParentGateWidget),
        matching: find.byType(Text),
      ))
      .map((text) => text.data ?? '')
      .firstWhere((text) => text.endsWith('= ?'));
  final parts = question.split(' ');
  final a = int.parse(parts[0]), b = int.parse(parts[2]);
  return parts[1] == '+' ? a + b : a - b;
}

/// One of the wrong answers the open parent gate offers.
int wrongParentGateAnswer(WidgetTester tester) => tester
    .widgetList<Text>(find.descendant(
        of: find.byType(OutlinedButton), matching: find.byType(Text)))
    .map((text) => int.parse(text.data!))
    .firstWhere((option) => option != _parentGateAnswer(tester));

/// Answers the question the open parent gate asks, and waits for it to close.
Future<void> passParentGate(WidgetTester tester) async {
  final answer = _parentGateAnswer(tester);
  await tester.tap(find.widgetWithText(OutlinedButton, '$answer'));
  await tester.pumpAndSettle();
}
