import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers the question the open parent gate asks, and waits for it to close.
Future<void> passParentGate(WidgetTester tester) async {
  final question = tester
      .widgetList<Text>(find.descendant(
        of: find.byType(ParentGateWidget),
        matching: find.byType(Text),
      ))
      .map((text) => text.data ?? '')
      .firstWhere((text) => text.endsWith('= ?'));
  final parts = question.split(' ');
  final a = int.parse(parts[0]), b = int.parse(parts[2]);
  final answer = parts[1] == '+' ? a + b : a - b;
  await tester.tap(find.widgetWithText(OutlinedButton, '$answer'));
  await tester.pumpAndSettle();
}
