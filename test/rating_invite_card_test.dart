import 'dart:convert';

import 'package:animal_sounds_flutter/pages/main_navigation_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/tabs/animals_tab.dart';
import 'package:animal_sounds_flutter/providers/rating_invite_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:animal_sounds_flutter/widgets/rating_invite_card.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layout_harness.dart';
import 'parent_gate_helper.dart';

final card = find.byType(RatingInviteCard);

RatingInviteProvider inviteOf(WidgetTester tester) => tester
    .element(find.byType(Navigator).first)
    .read<RatingInviteProvider>();

/// Covers the page with another one, finishes a game there and goes back. Ends
/// with the first frame in which the page can be seen again.
Future<void> playOnAnotherPage(WidgetTester tester) async {
  final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
  navigator.push(MaterialPageRoute<void>(builder: (_) => const Text('game')));
  await tester.pumpAndSettle();
  inviteOf(tester).finishedSomething();
  navigator.pop();
  await tester.pump();
}

Future<Map<String, dynamic>> savedRecord() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  return jsonDecode(prefs.getString('rating_invite')!) as Map<String, dynamic>;
}

void main() {
  late List<String> opened;
  late List<(String, Map<String, Object>?)> events;

  /// The start of the addresses that this device can open.
  late List<String> openable;

  List<String> actions() => [
        for (final (name, parameters) in events)
          if (name == 'rating_invite_action') parameters!['action'] as String,
      ];

  setUpAll(loadAppFonts);

  setUp(() {
    opened = [];
    events = [];
    openable = ['market:', 'https:'];
    ExternalLinks.setOpenerForTesting((url) async {
      opened.add(url);
      return openable.any(url.startsWith);
    });
    AnalyticsService()
        .setBackend((name, parameters) async => events.add((name, parameters)));
  });

  tearDown(() {
    ExternalLinks.setOpenerForTesting(null);
    AnalyticsService().setBackend(null);
    AdService().resetEntitlementForTesting();
  });

  Future<void> openHome(WidgetTester tester, {bool adsRemoved = true}) =>
      pumpPage(tester, const MainNavigationPage(),
          language: 'en-US', width: 360, adsRemoved: adsRemoved);

  Future<void> chooseTab(WidgetTester tester, String key) async {
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text(key.tr())));
    await tester.pump();
  }

  /// Opens the dashboard as the profile tab does, after the start of the app.
  Future<void> openDashboard(WidgetTester tester) async {
    await pumpPage(tester, const Scaffold(body: Text('profile')),
        language: 'en-US', width: 360);
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const ParentDashboardPage()));
    await tester.pumpAndSettle();
  }

  group('on the animals tab', () {
    Offset firstAnimal(WidgetTester tester) => tester.getTopLeft(find
        .descendant(of: find.byType(SliverGrid), matching: find.byType(Pressable))
        .first);

    testWidgets('it is not there when the app opens', (tester) async {
      await openHome(tester);
      expect(card, findsNothing);
      expect(events.where((event) => event.$1.startsWith('rating')), isEmpty);
    });

    testWidgets('it stands in the first frame after a game', (tester) async {
      await openHome(tester);
      await chooseTab(tester, 'tab_games');
      await playOnAnotherPage(tester);
      await tester.pumpAndSettle();
      expect(find.byType(RatingInviteCard, skipOffstage: false), findsNothing);

      await chooseTab(tester, 'tab_animals');
      expect(card, findsOneWidget);
      expect((await savedRecord())['timesShown'], 1);
      expect(events.where((event) => event.$1 == 'rating_invite_shown').single.$2,
          {'count': 1});

      final before = firstAnimal(tester);
      await tester.pumpAndSettle();
      expect(firstAnimal(tester), before);
    });

    testWidgets('it stands in the first frame after a painting above the tab',
        (tester) async {
      await openHome(tester);
      await playOnAnotherPage(tester);
      expect(card, findsOneWidget);
      final height = tester.getSize(card).height;
      await tester.pumpAndSettle();
      expect(tester.getSize(card).height, height);
    });

    testWidgets('a back gesture uncovers the tab with the card in place',
        (tester) async {
      Future<void> gesture(String method, [double? progress]) async {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.backGesture.name,
          SystemChannels.backGesture.codec.encodeMethodCall(MethodCall(
            method,
            progress == null
                ? null
                : {
                    'touchOffset': [5.0, 300.0],
                    'progress': progress,
                    'swipeEdge': 0,
                  },
          )),
          (_) {},
        );
        await tester.pump();
      }

      await openHome(tester);
      tester.state<NavigatorState>(find.byType(Navigator).first).push(
          MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('painting'))));
      await tester.pumpAndSettle();
      inviteOf(tester).finishedSomething();
      expect(find.byType(AnimalsTab), findsNothing);

      await gesture('startBackGesture', 0.0);
      await gesture('updateBackGestureProgress', 0.4);
      // Both pages are visible under the finger.
      expect(find.text('painting'), findsOneWidget);
      expect(find.byType(AnimalsTab), findsOneWidget);
      expect(card, findsOneWidget);

      await gesture('commitBackGesture');
      await tester.pumpAndSettle();
      expect(find.text('painting'), findsNothing);
      expect(card, findsOneWidget);
      expect((await savedRecord())['timesShown'], 1);
    });

    testWidgets('it does not come while the tab is on the screen',
        (tester) async {
      await openHome(tester);
      final before = firstAnimal(tester);
      inviteOf(tester).finishedSomething();
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      expect(firstAnimal(tester), before);
    });

    testWidgets('it can be seen even if the animals were scrolled',
        (tester) async {
      await openHome(tester);
      final position = tester
          .state<ScrollableState>(find
              .ancestor(
                  of: find.byType(SliverGrid), matching: find.byType(Scrollable))
              .first)
          .position;
      await tester.dragFrom(const Offset(180, 500), const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(500));
      await playOnAnotherPage(tester);
      await tester.pumpAndSettle();

      final navigationTop = tester.getRect(find.byType(NavigationBar)).top;
      expect(tester.getRect(card).bottom, lessThan(navigationTop));
      expect(card.hitTestable(), findsOneWidget);
    });

    testWidgets('the banner is not next to it', (tester) async {
      await openHome(tester, adsRemoved: false);
      await playOnAnotherPage(tester);
      await tester.pumpAndSettle();
      final banner = tester.getRect(find.byType(BannerAdWidget).first);
      expect(banner.height, 50);
      expect(tester.getRect(card).top - banner.bottom, greaterThan(100));
    });

    testWidgets('"Later" takes it away for this launch', (tester) async {
      await openHome(tester);
      await playOnAnotherPage(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('rating_invite_later'.tr()));
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      expect(find.byType(ParentGateWidget), findsNothing);
      expect(opened, isEmpty);
      expect(actions(), ['later']);

      await playOnAnotherPage(tester);
      await tester.pumpAndSettle();
      expect(card, findsNothing);
    });

    testWidgets('it is gone after a full-screen ad', (tester) async {
      await openHome(tester);
      await playOnAnotherPage(tester);
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
      AdService().lastFullScreenAd = DateTime(2027);
      await playOnAnotherPage(tester);
      expect(card, findsNothing);
    });
  });

  group('"Rate"', () {
    Future<void> tapRate(WidgetTester tester) async {
      await openHome(tester);
      await playOnAnotherPage(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('rating_invite_rate'.tr()));
      await tester.pumpAndSettle();
    }

    testWidgets('asks the parent gate before it opens the store',
        (tester) async {
      await tapRate(tester);
      expect(find.byType(ParentGateWidget), findsOneWidget);
      expect(opened, isEmpty);

      await passParentGate(tester);
      final uri = Uri.parse(opened.single);
      expect(uri.scheme, 'market');
      expect(uri.queryParameters['id'], 'com.devork.animalsounds');
      expect(uri.queryParameters['referrer'],
          contains('utm_campaign=rating_invite'));
      expect(card, findsNothing);
      expect(actions(), ['rate']);
      expect((await savedRecord())['closed'], isTrue);
    });

    testWidgets('changes nothing if the gate is not passed', (tester) async {
      await tapRate(tester);
      final before = await savedRecord();
      await tester.tap(find.text('cancel'.tr()));
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
      expect(opened, isEmpty);
      expect(actions(), isEmpty);
      expect(await savedRecord(), before);

      // The card still works.
      await tester.tap(find.text('rating_invite_rate'.tr()));
      await tester.pumpAndSettle();
      expect(find.byType(ParentGateWidget), findsOneWidget);
    });

    testWidgets('counts as "Later" if no app can open the store',
        (tester) async {
      openable = [];
      await tapRate(tester);
      await passParentGate(tester);
      expect(opened, hasLength(2));
      expect(find.textContaining('id=com.devork.animalsounds'), findsWidgets);
      expect(card, findsNothing);
      expect(actions(), ['later']);
      final record = await savedRecord();
      expect(record['closed'], isFalse);
      expect(record['waitDays'], 14);
    });
  });

  group('in the parent dashboard', () {
    Future<void> tapRow(WidgetTester tester) async {
      final row = find.text('rate_app'.tr());
      await tester.scrollUntilVisible(row, 300,
          scrollable: find
              .byWidgetPredicate((widget) =>
                  widget is Scrollable && widget.axis == Axis.vertical)
              .first);
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
    }

    testWidgets('it stands on top, without a game before', (tester) async {
      await openDashboard(tester);
      expect(card.hitTestable(), findsOneWidget);
      expect((await savedRecord())['timesShown'], 1);
    });

    testWidgets('"Rate" does not ask the parent gate a second time',
        (tester) async {
      await openDashboard(tester);
      await tester.tap(find.text('rating_invite_rate'.tr()));
      await tester.pumpAndSettle();
      expect(find.byType(ParentGateWidget), findsNothing);
      expect(Uri.parse(opened.single).queryParameters['id'],
          'com.devork.animalsounds');
      expect(card, findsNothing);
      expect(actions(), ['rate']);
      expect((await savedRecord())['closed'], isTrue);
    });

    testWidgets('the row opens the store and ends the invitation',
        (tester) async {
      await openDashboard(tester);
      await tapRow(tester);
      expect(find.byType(ParentGateWidget), findsNothing);
      expect(Uri.parse(opened.single).queryParameters['id'],
          'com.devork.animalsounds');
      expect((await savedRecord())['closed'], isTrue);
      expect(find.byType(RatingInviteCard, skipOffstage: false), findsNothing);
      expect(actions(), isEmpty);
    });

    testWidgets('the row says so if the store cannot be opened',
        (tester) async {
      openable = [];
      await openDashboard(tester);
      await tapRow(tester);
      expect(find.textContaining('id=com.devork.animalsounds'), findsWidgets);
      expect((await savedRecord())['closed'], isFalse);
    });
  });

  group('looks', () {
    testWidgets('it shows no stars', (tester) async {
      await openDashboard(tester);
      final icons = tester
          .widgetList<Icon>(find.descendant(of: card, matching: find.byType(Icon)))
          .map((icon) => icon.icon);
      expect(icons, [Icons.shield_rounded]);
    });

    testWidgets('a screen reader reads the texts and both buttons',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await openDashboard(tester);
      for (final key in ['label', 'title', 'body']) {
        expect(find.semantics.byLabel('rating_invite_$key'.tr()), findsOne);
      }
      for (final key in ['rate', 'later']) {
        expect(
          tester.getSemantics(find.text('rating_invite_$key'.tr())),
          isSemantics(
              label: 'rating_invite_$key'.tr(),
              isButton: true,
              hasTapAction: true),
        );
      }
      semantics.dispose();
    });

    for (final language in languages) {
      testWidgets('it fits in $language, also with large text', (tester) async {
        final problems = <String>[];
        for (final width in phoneWidths) {
          for (final scale in [1.0, 1.5]) {
            final where = '$width px, ${scale}x';
            final previous = FlutterError.onError;
            FlutterError.onError = (details) {
              final text = details.exceptionAsString();
              if (!text.contains('overflowed')) return previous?.call(details);
              problems.add('$where: ${text.split('\n').first}');
            };
            await pumpPage(tester, const AnimalsTab(),
                language: language,
                width: width,
                textScale: scale,
                adsRemoved: false);
            await playOnAnotherPage(tester);
            await tester.pumpAndSettle();
            FlutterError.onError = previous;

            expect(card, findsOneWidget, reason: where);
            for (final key in ['label', 'title', 'body', 'rate', 'later']) {
              final text = find.text('rating_invite_$key'.tr());
              expect(text, findsOneWidget, reason: '$where $key');
              final paragraph = tester.renderObject<RenderParagraph>(find
                  .descendant(of: text, matching: find.byType(RichText)));
              expect(paragraph.didExceedMaxLines, isFalse, reason: '$where $key');
            }
            for (final button in [
              find.widgetWithText(FilledButton, 'rating_invite_rate'.tr()),
              find.widgetWithText(TextButton, 'rating_invite_later'.tr()),
            ]) {
              final size = tester.getSize(button);
              expect(size.height, greaterThanOrEqualTo(48), reason: where);
              expect(size.width, greaterThanOrEqualTo(48), reason: where);
            }

            // Arabic runs from right to left: the shield stands on the right.
            final shield = tester.getCenter(
                find.descendant(of: card, matching: find.byType(Icon)));
            final onTheRight = shield.dx > tester.getCenter(card).dx;
            expect(onTheRight, language == 'ar-SA', reason: where);
          }
        }
        expect(problems, isEmpty);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 4));
      });
    }
  });
}
