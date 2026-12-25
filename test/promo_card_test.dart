import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/models/promoted_app.dart';
import 'package:animal_sounds_flutter/pages/main_navigation_page.dart';
import 'package:animal_sounds_flutter/pages/tabs/explore_tab.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:animal_sounds_flutter/services/purchase_service.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:animal_sounds_flutter/widgets/matching_pair.dart';
import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:animal_sounds_flutter/widgets/promo_card.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_purchase_store.dart';
import 'layout_harness.dart';
import 'parent_gate_helper.dart';

final card = find.byType(PromoCard);
final closeButton =
    find.descendant(of: card, matching: find.byType(IconButton));

void main() {
  late List<String> opened;
    /// Name and parameters.
  late List<String> events;

  /// The start of the addresses that this device can open.
  late List<String> openable;

  List<String> promoEvents() =>
      [for (final event in events) if (event.startsWith('promo')) event];

  Future<Map<String, dynamic>?> savedPromo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final saved = prefs.getString('promo_card');
    return saved == null
        ? null
        : (jsonDecode(saved) as Map<String, dynamic>)['animal_match']
            as Map<String, dynamic>;
  }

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
        .setBackend((name, parameters) async => events.add('$name $parameters'));
  });

  tearDown(() {
    ExternalLinks.setOpenerForTesting(null);
    AnalyticsService().setBackend(null);
    AdService().resetEntitlementForTesting();
  });

  Future<void> openHome(WidgetTester tester,
          {bool? adsRemoved = false,
          PurchaseStore? store,
          String language = 'en-US',
          double width = 360,
          double textScale = 1,
          bool inviteDue = false}) =>
      pumpPage(tester, const MainNavigationPage(),
          language: language,
          width: width,
          textScale: textScale,
          adsRemoved: adsRemoved,
          store: store,
          saved: {
            ...usedApp,
            'rating_invite': jsonEncode({'daysOpened': 3, 'closed': !inviteDue}),
          });

  /// Ends with the first frame that shows the tab.
  Future<void> chooseTab(WidgetTester tester, String key) async {
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text(key.tr())));
    await tester.pump();
  }

  Future<void> openExplore(WidgetTester tester, {PurchaseStore? store}) async {
    await openHome(tester, store: store);
    await chooseTab(tester, 'tab_explore');
    await tester.pumpAndSettle();
    expect(card, findsOneWidget);
  }

  Finder collection() => find.text('collection_title'.tr());

  ScrollPosition position(WidgetTester tester) => tester
      .state<ScrollableState>(find
          .descendant(
              of: find.byType(ExploreTab), matching: find.byType(Scrollable))
          .first)
      .position;

  group('on the Explore tab', () {
    testWidgets('it is not there when the app opens', (tester) async {
      await openHome(tester);
      expect(find.byType(PromoCard, skipOffstage: false), findsNothing);
      expect(promoEvents(), isEmpty);
      expect(await savedPromo(), isNull);
    });

    testWidgets('it stands in the first frame', (tester) async {
      await openHome(tester);
      await chooseTab(tester, 'tab_explore');
      expect(card, findsOneWidget);
      expect(promoEvents(), ['promo_shown {app: animal_match}']);
      expect((await savedPromo())!['lastShown'], isNotNull);

      final before = tester.getTopLeft(collection());
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(collection()), before);
    });

    testWidgets('it stands below the animal of the day', (tester) async {
      await openExplore(tester);
      final daily = tester.getRect(
          find.widgetWithIcon(ElevatedButton, Icons.auto_awesome_rounded));
      expect(tester.getRect(card).top, greaterThan(daily.bottom));
      expect(tester.getRect(card).bottom,
          lessThan(tester.getRect(collection()).top));
    });

    testWidgets('it stays while the child looks at other tabs', (tester) async {
      await openExplore(tester);
      await chooseTab(tester, 'tab_animals');
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      await chooseTab(tester, 'tab_explore');
      expect(card, findsOneWidget);
      expect(promoEvents(), hasLength(1));
    });

    testWidgets('it is the only advertising there', (tester) async {
      await openExplore(tester);
      expect(find.byType(BannerAdWidget), findsNothing);
      await chooseTab(tester, 'tab_animals');
      expect(find.byType(BannerAdWidget), findsOneWidget);
    });

    testWidgets('the invitation to rate the app goes first', (tester) async {
      await openHome(tester, inviteDue: true);
      await chooseTab(tester, 'tab_explore');
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      expect(promoEvents(), isEmpty);
      expect(await savedPromo(), isNull);
    });

    testWidgets('a family that removed ads does not see it', (tester) async {
      await openHome(tester, adsRemoved: true);
      await chooseTab(tester, 'tab_explore');
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      expect(promoEvents(), isEmpty);
      expect(await savedPromo(), isNull);
    });

    testWidgets('it waits until it is known whether ads were removed',
        (tester) async {
      await openHome(tester, adsRemoved: null);
      await chooseTab(tester, 'tab_explore');
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      expect(await savedPromo(), isNull);
      // The app waits some seconds for the answer of the store.
      await tester.pump(const Duration(seconds: 4));
    });
  });

  group('a scrolled list keeps its place', () {
    testWidgets('no card comes into it', (tester) async {
      await openHome(tester);
      AdService().lastFullScreenAd = DateTime(2027);
      await chooseTab(tester, 'tab_explore');
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(180, 500), const Offset(0, -150));
      await tester.pumpAndSettle();
      expect(position(tester).pixels, greaterThan(50));
      final before = tester.getTopLeft(collection());

      await chooseTab(tester, 'tab_games');
      AdService().lastFullScreenAd = null;
      await chooseTab(tester, 'tab_explore');
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      expect(tester.getTopLeft(collection()), before);
      expect(await savedPromo(), isNull);
    });

    Finder achievements() => find.text('achievements_title'.tr());

    /// Scrolls until [pixels] of the card, and of the space of 20 below it, are
    /// under the bar of the page.
    Future<void> hideCard(WidgetTester tester, double pixels) async {
      const bar = kToolbarHeight;
      final way = tester.getRect(card).top + pixels - bar;
      // On a screen this low the page can be scrolled that far.
      tester.view.physicalSize = const Size(360, 440) * 2;
      await tester.pumpAndSettle();
      position(tester).jumpTo(position(tester).pixels + way);
      await tester.pumpAndSettle();
      expect(tester.getRect(card).top, moreOrLessEquals(bar - pixels));
    }

    testWidgets('when an ad takes the card away', (tester) async {
      await openExplore(tester);
      await hideCard(tester, tester.getSize(card).height + 20);
      final before = tester.getTopLeft(achievements()).dy;

      await chooseTab(tester, 'tab_games');
      AdService().lastFullScreenAd = DateTime(2027);
      await chooseTab(tester, 'tab_explore');
      expect(card, findsNothing);
      expect(tester.getTopLeft(achievements()).dy, moreOrLessEquals(before));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(achievements()).dy, moreOrLessEquals(before));
    });

    testWidgets('when a purchase takes the card away', (tester) async {
      final store = FakePurchaseStore();
      addTearDown(store.close);
      await openExplore(tester, store: store);
      final purchase = tester
          .element(find.byType(MainNavigationPage))
          .read<PurchaseProvider>();
      unawaited(purchase.initialize());
      await tester.pump(const Duration(seconds: 2));
      expect(card, findsOneWidget);
      await hideCard(tester, tester.getSize(card).height + 20);
      final before = tester.getTopLeft(achievements()).dy;

      await chooseTab(tester, 'tab_profile');
      store.emit([ownedPurchase(status: PurchaseStatus.purchased)]);
      await tester.pumpAndSettle();
      expect(purchase.adsRemoved, isTrue);
      await chooseTab(tester, 'tab_explore');
      expect(card, findsNothing);
      expect(tester.getTopLeft(achievements()).dy, moreOrLessEquals(before));
    });

    testWidgets('when half of the card is closed', (tester) async {
      await openExplore(tester);
      await hideCard(tester, 20);
      final visible = tester.getRect(card).height - 20;
      final before = tester.getTopLeft(collection()).dy;
      // The button is partly under the bar; its lower half is still there.
      await tester.tapAt(tester.getRect(closeButton).bottomCenter -
          const Offset(0, 8));
      await tester.pump();
      expect(card, findsNothing);
      // Only the visible part, and the space below it, closes up.
      expect(tester.getTopLeft(collection()).dy,
          moreOrLessEquals(before - visible - 20));
    });
  });

  group('closing', () {
    testWidgets('works at once, without the parent gate', (tester) async {
      await openHome(tester);
      await chooseTab(tester, 'tab_explore');
      await tester.tap(closeButton);
      await tester.pump();
      expect(card, findsNothing);
      expect(find.byType(ParentGateWidget), findsNothing);
      expect(opened, isEmpty);
      expect(promoEvents().last,
          'promo_action {app: animal_match, action: close}');
      final saved = (await savedPromo())!;
      expect(saved['closedAt'], isNotNull);
      expect(saved['opened'], isFalse);

      await chooseTab(tester, 'tab_animals');
      await chooseTab(tester, 'tab_explore');
      expect(card, findsNothing);
    });

    testWidgets('a finger next to the button does not open the gate',
        (tester) async {
      await openExplore(tester);
      final button = tester.getRect(closeButton);
      await tester.tapAt(button.centerLeft - const Offset(12, 0));
      await tester.pumpAndSettle();
      expect(find.byType(ParentGateWidget), findsNothing);
      expect(card, findsOneWidget);
    });
  });

  group('the store', () {
    Future<void> tapCard(WidgetTester tester) async {
      await openExplore(tester);
      await tester.tap(find.text('animal_match_name'.tr()));
      await tester.pumpAndSettle();
    }

    testWidgets('opens only after the parent gate', (tester) async {
      await tapCard(tester);
      expect(find.byType(ParentGateWidget), findsOneWidget);
      expect(opened, isEmpty);

      await passParentGate(tester);
      final uri = Uri.parse(opened.single);
      expect(uri.scheme, 'market');
      expect(uri.queryParameters['id'], 'com.devork.animalmatch');
      expect(Uri.splitQueryString(uri.queryParameters['referrer']!), {
        'utm_source': 'animalsounds',
        'utm_medium': 'app',
        'utm_campaign': 'explore_promo',
      });
      expect(card, findsNothing);
      expect(promoEvents().last,
          'promo_action {app: animal_match, action: open}');
      expect((await savedPromo())!['opened'], isTrue);
    });

    testWidgets('stays closed if the gate is not passed', (tester) async {
      await tapCard(tester);
      final before = await savedPromo();
      await tester.tap(find.text('cancel'.tr()));
      await tester.pumpAndSettle();
      expect(opened, isEmpty);
      expect(card, findsOneWidget);
      expect(promoEvents(), hasLength(1));
      expect(await savedPromo(), before);

      // The card still works.
      await tester.tap(find.text('animal_match_name'.tr()));
      await tester.pumpAndSettle();
      expect(find.byType(ParentGateWidget), findsOneWidget);
    });

    testWidgets('that cannot be opened does not use up the app',
        (tester) async {
      openable = [];
      await tapCard(tester);
      await passParentGate(tester);
      expect(opened, hasLength(2));
      expect(find.textContaining('id=com.devork.animalmatch'), findsOneWidget);
      expect(card, findsOneWidget);
      expect(promoEvents(), hasLength(1));
      expect((await savedPromo())!['opened'], isFalse);
    });
  });

  group('looks', () {
    testWidgets('it uses the picture of the card in the parent dashboard',
        (tester) async {
      await openExplore(tester);
      expect(find.descendant(of: card, matching: find.byType(MatchingPair)),
          findsOneWidget);
    });

    testWidgets('a screen reader can use it', (tester) async {
      final semantics = tester.ensureSemantics();
      await openExplore(tester);
      expect(
        tester.getSemantics(closeButton),
        isSemantics(tooltip: 'Close', isButton: true, hasTapAction: true),
      );
      expect(find.semantics.byLabel('app_promo_label'.tr()), findsOne);
      expect(
        tester.getSemantics(find.text('animal_match_name'.tr())),
        isSemantics(hasTapAction: true),
      );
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
            await openHome(tester,
                language: language, width: width, textScale: scale);
            // The other tabs are laid out as well; only the card counts here.
            problems.clear();
            await chooseTab(tester, 'tab_explore');
            await tester.pumpAndSettle();
            FlutterError.onError = previous;
            expect(problems, isEmpty);

            expect(card, findsOneWidget, reason: where);
            for (final key in [
              'app_promo_label', 'app_promo_title', 'animal_match_name',
              'animal_match_desc', 'more_apps_note', //
            ]) {
              final text =
                  find.descendant(of: card, matching: find.text(key.tr()));
              expect(text, findsOneWidget, reason: '$where $key');
              final paragraph = tester.renderObject<RenderParagraph>(find
                  .descendant(of: text, matching: find.byType(RichText)));
              expect(paragraph.didExceedMaxLines, isFalse, reason: '$where $key');
            }
            final button = tester.getSize(closeButton);
            expect(button.height, greaterThanOrEqualTo(48), reason: where);
            expect(button.width, greaterThanOrEqualTo(48), reason: where);

            // Arabic runs from right to left: the button stands on the left.
            final onTheLeft =
                tester.getCenter(closeButton).dx < tester.getCenter(card).dx;
            expect(onTheLeft, language == 'ar-SA', reason: where);
          }
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 4));
      });

      testWidgets('Vehicle Sounds will fit in $language', (tester) async {
        for (final scale in [1.0, 1.5]) {
          await pumpPage(
            tester,
            const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: PromoCard(app: PromotedApp.vehicleSounds),
              ),
            ),
            language: language,
            width: 320,
            textScale: scale,
          );
          expect(tester.takeException(), isNull, reason: '${scale}x');
          expect(find.text('vehicle_sounds_name'.tr()), findsOneWidget);
          expect(find.text('vehicle_sounds_desc'.tr()), findsOneWidget);
        }
      });

      test('its texts say whose app it is, and that it is an ad: $language',
          () {
        final texts = jsonDecode(
                File('assets/translations/$language.json').readAsStringSync())
            as Map<String, dynamic>;
        const ad = {
          'ar-SA': 'إعلان', 'de-DE': 'Werbung', 'en-US': 'Ad',
          'es-ES': 'Anuncio', 'hi-IN': 'विज्ञापन', 'pt-BR': 'Anúncio',
          'ru-RU': 'Реклама', 'tr-TR': 'Reklam', //
        };
        expect(texts['app_promo_label'], ad[language]);
        expect(texts['app_promo_title'], isNotEmpty);
        expect(texts['more_apps_note'],
            allOf(contains('DevOrk'), contains('Google Play')));
        for (final app in PromotedApp.values) {
          expect(texts['${app.id}_name'], isNotEmpty);
          expect(texts['${app.id}_desc'], isNotEmpty);
        }
      });
    }
  });

  group('the source', () {
    String textOf(String path) => File(path).readAsStringSync();

    test('the card stands on the Explore tab only, which has no banner', () {
      final users = [
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File && file.path.endsWith('.dart'))
            if (file.readAsStringSync().contains('child: PromoCard('))
              file.uri.pathSegments.last,
      ];
      expect(users, ['explore_tab.dart']);
      expect(textOf('lib/pages/tabs/explore_tab.dart'),
          isNot(contains('BannerAdWidget')));
    });
  });
}
