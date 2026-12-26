import 'dart:io';

import 'package:animal_sounds_flutter/models/achievement.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/widgets/badge_sign.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A new badge is a small medal in the corner. It must never stand between a
/// child and the animal.
void main() {
  late List<Achievement> badges;
  late int taps;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final provider = AchievementProvider();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    badges = provider.achievements;
    taps = 0;
  });

  Future<OverlayState> open(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => taps++,
        child: const SizedBox.expand(),
      ),
    ));
    return tester.state<NavigatorState>(find.byType(Navigator)).overlay!;
  }

  final sign = find.byType(BadgeSign);

  testWidgets('it is small, takes no touch and goes by itself', (tester) async {
    BadgeSigns.show(await open(tester), badges.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(sign, findsOneWidget);
    final medal = tester.getRect(
        find.descendant(of: sign, matching: find.byType(DecoratedBox)).first);
    expect(medal.longestSide, lessThanOrEqualTo(64));
    expect(medal.center.dx, greaterThan(700), reason: 'in the corner');
    await tester.tapAt(medal.center);
    await tester.tapAt(const Offset(400, 300));
    expect(taps, 2);
    await tester.pump(BadgeSign.time);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(sign, findsNothing);
  });

  testWidgets('several come one after the other', (tester) async {
    final overlay = await open(tester);
    for (final badge in badges.take(3)) {
      BadgeSigns.show(overlay, badge);
    }
    for (final badge in badges.take(3)) {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.widget<BadgeSign>(sign).badge, badge);
      await tester.pump(BadgeSign.time);
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();
    expect(sign, findsNothing);
  });

  testWidgets('one that is lost with the app does not stop the next',
      (tester) async {
    BadgeSigns.show(await open(tester), badges[0]);
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    BadgeSigns.show(await open(tester), badges[1]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(sign, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  test('nothing of the app happens only inside an assert', () {
    // Asserts are not part of the package that is sent out. The timer of the
    // sign once began in one: no test saw that the medal stayed for ever.
    final sources = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    expect(sources, isNotEmpty);
    for (final file in sources) {
      expect(file.readAsStringSync(), isNot(contains(RegExp(r'^\s+assert\(.*\b_', multiLine: true))),
          reason: file.path);
    }
  });
}
