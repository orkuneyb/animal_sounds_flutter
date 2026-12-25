import 'package:animal_sounds_flutter/models/achievement.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/widgets/achievement_unlock_dialog.dart';
import 'package:animal_sounds_flutter/widgets/medal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RouteCounter extends NavigatorObserver {
  int open = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => open++;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => open--;
}

void main() {
  late List<Achievement> achievements;
  late _RouteCounter routes;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final provider = AchievementProvider();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    achievements = provider.achievements;
  });

  Future<BuildContext> pumpPage(WidgetTester tester) async {
    late BuildContext pageContext;
    routes = _RouteCounter();
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [routes],
      home: Builder(builder: (context) {
        pageContext = context;
        return const Scaffold(body: Text('page'));
      }),
    ));
    return pageContext;
  }

  int openRoutes(WidgetTester tester) => routes.open;

  testWidgets('a second tap does not close the page underneath',
      (tester) async {
    final context = await pumpPage(tester);
    showAchievementUnlockDialog(context, achievements.first);
    await tester.pump(const Duration(milliseconds: 500));
    expect(openRoutes(tester), 2);

    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(seconds: 4));

    expect(openRoutes(tester), 1);
    expect(find.text('page'), findsOneWidget);
  });

  testWidgets('it says what was won, and goes after three seconds',
      (tester) async {
    final context = await pumpPage(tester);
    final badge = achievements.firstWhere((badge) => badge.maxProgress > 1);
    showAchievementUnlockDialog(context, badge);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2800));
    for (final text in [
      'achievement_unlocked', badge.title, badge.description,
      'achievement_great_job', //
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.byIcon(badge.iconData), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(openRoutes(tester), 1);
    expect(find.text(badge.title), findsNothing);
  });

  testWidgets('a screen reader can close it', (tester) async {
    final semantics = tester.ensureSemantics();
    final context = await pumpPage(tester);
    showAchievementUnlockDialog(context, achievements.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.semantics.byLabel(achievements.first.title), findsOne);
    expect(openRoutes(tester), 2);
    tester.semantics.tap(find.semantics.byLabel('Dismiss'));
    await tester.pump();
    expect(openRoutes(tester), 1);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('page'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('its texts have no lines under them', (tester) async {
    final context = await pumpPage(tester);
    showAchievementUnlockDialog(context, achievements.first);
    await tester.pump(const Duration(milliseconds: 500));
    final texts = tester.widgetList<RichText>(find.byType(RichText));
    expect(texts.length, greaterThan(3));
    for (final text in texts) {
      expect(text.text.style?.decoration ?? TextDecoration.none,
          TextDecoration.none,
          reason: text.text.toPlainText());
    }
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('nothing of it is cut on a low screen', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 260);
    addTearDown(tester.view.reset);
    final context = await pumpPage(tester);
    showAchievementUnlockDialog(context, achievements.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(tester.takeException(), isNull);
    final sheet = tester.getRect(find.byType(PaperSheet));
    expect(sheet.top, greaterThanOrEqualTo(0));
    expect(sheet.bottom, lessThanOrEqualTo(260));
    final medal = find.descendant(
        of: find.byType(Medal), matching: find.byType(DecoratedBox));
    expect(
        (tester.widget<DecoratedBox>(medal.first).decoration as BoxDecoration)
            .color,
        Tones.gold,
        reason: 'it is won');
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('two celebrations opened together both close on their own',
      (tester) async {
    final context = await pumpPage(tester);
    showAchievementUnlockDialog(context, achievements[0]);
    showAchievementUnlockDialog(context, achievements[1]);
    await tester.pump(const Duration(milliseconds: 500));
    expect(openRoutes(tester), 3);

    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(openRoutes(tester), 1);
    expect(find.text('page'), findsOneWidget);
  });
}
