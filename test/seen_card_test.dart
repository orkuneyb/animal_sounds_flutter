import 'package:animal_sounds_flutter/widgets/seen_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A card counts as shown when a person can have seen it, not when the page
/// it stands on was opened.
void main() {
  late int seen;
  setUp(() => seen = 0);

  final scroll = ScrollController();

  /// A list 600 high with a card 200 high, [above] pixels below its top.
  Future<void> open(WidgetTester tester, double above,
      {GlobalKey<NavigatorState>? navigator}) async {
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigator,
      home: SingleChildScrollView(
        controller: scroll,
        child: Column(children: [
          SizedBox(height: above),
          SeenCard(onSeen: () => seen++, child: const SizedBox(height: 200)),
          const SizedBox(height: 1000),
        ]),
      ),
    ));
  }

  testWidgets('one in view counts with the first frame, once', (tester) async {
    await open(tester, 100);
    expect(seen, 1);
    scroll.jumpTo(50);
    await tester.pump();
    await open(tester, 120);
    await tester.pump();
    expect(seen, 1);
  });

  testWidgets('one below the edge counts once half of it is in view',
      (tester) async {
    await open(tester, 700);
    expect(seen, 0);
    scroll.jumpTo(190);
    await tester.pump();
    expect(seen, 0, reason: '90 of 200 are in view');
    scroll.jumpTo(200);
    await tester.pump();
    expect(seen, 1);
    scroll.jumpTo(300);
    await tester.pump();
    expect(seen, 1);
  });

  testWidgets('one that was passed quickly in a jump does not count',
      (tester) async {
    await open(tester, 700);
    scroll.jumpTo(1000);
    await tester.pump();
    expect(seen, 0);
  });

  testWidgets('one under another page does not count', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await open(tester, 700, navigator: navigator);
    navigator.currentState!.push(PageRouteBuilder<void>(
        opaque: false, pageBuilder: (_, _, _) => const SizedBox()));
    await tester.pumpAndSettle();
    scroll.jumpTo(300);
    await tester.pump();
    expect(seen, 0);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    scroll.jumpTo(301);
    await tester.pump();
    expect(seen, 1);
  });

  testWidgets('one that left the page does not count', (tester) async {
    await open(tester, 100);
    seen = 0;
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(seen, 0);
    expect(tester.takeException(), isNull);
  });
}
