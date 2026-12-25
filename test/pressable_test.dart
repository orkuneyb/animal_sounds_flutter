import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every big button of the app is a [Pressable]; a screen reader has to be
/// able to press it, not only to read it out.
void main() {
  Widget app(Widget child) => MaterialApp(home: Center(child: child));

  testWidgets('a labelled button can be pressed by a screen reader',
      (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(app(Pressable(
      onTap: () => taps++,
      semanticLabel: 'Play',
      child: const Text('picture'),
    )));

    final node = tester.getSemantics(find.byType(Pressable));
    expect(node,
        isSemantics(label: 'Play', isButton: true, hasTapAction: true));
    tester.semantics.tap(find.semantics.byLabel('Play'));
    expect(taps, 1);
    semantics.dispose();
  });

  testWidgets('a button without a label is read by its text and pressed once',
      (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(app(Pressable(
      onTap: () => taps++,
      child: const Text('Album'),
    )));

    tester.semantics.tap(find.semantics.byLabel('Album'));
    expect(taps, 1);
    semantics.dispose();
  });
}
