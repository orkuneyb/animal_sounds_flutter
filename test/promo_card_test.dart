import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/models/promoted_app.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:animal_sounds_flutter/services/purchase_service.dart';
import 'package:animal_sounds_flutter/today/day_photo.dart';
import 'package:animal_sounds_flutter/today/week_sheet.dart';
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
import 'today_harness.dart';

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
          double height = 720,
          double textScale = 1,
          bool inviteDue = false}) =>
      openApp(tester,
          language: language,
          width: width,
          height: height,
          textScale: textScale,
          adsRemoved: adsRemoved,
          store: store,
          saved: {
            ...usedApp,
            'rating_invite': jsonEncode({'daysOpened': 3, 'closed': !inviteDue}),
          });

  Future<void> openWithCard(WidgetTester tester, {PurchaseStore? store}) async {
    await openHome(tester, store: store);
    await visitToday(tester);
    expect(card, findsOneWidget);
  }

  group('on the Today page', () {
    testWidgets('it does not count before the page is opened', (tester) async {
      await openHome(tester);
      expect(card, findsNothing);
      expect(promoEvents(), isEmpty);
      expect(await savedPromo(), isNull);
    });

    testWidgets('it stands in the first frame', (tester) async {
      await openHome(tester);
      await openToday(tester);
      expect(card, findsOneWidget);
      final before = tester.getTopLeft(find.byType(WeekSheet)).dy;
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(WeekSheet)).dy, before);
      expect(promoEvents(), ['promo_shown {app: animal_match}']);
      expect((await savedPromo())!['lastShown'], isNotNull);
    });

    testWidgets('it stands below the animal of the day', (tester) async {
      await openWithCard(tester);
      final place = tester.getRect(card);
      expect(place.top, greaterThan(tester.getRect(find.byType(DayPhoto)).bottom));
      expect(place.bottom, lessThan(tester.getRect(find.byType(WeekSheet)).top));
    });

    testWidgets('it does not count until it was scrolled into view',
        (tester) async {
      await openHome(tester, height: 480);
      await visitToday(tester);
      expect(card, findsOneWidget);
      expect(tester.getRect(card).top, greaterThan(400));
      expect(promoEvents(), isEmpty);
      expect(await savedPromo(), isNull);

      await leaveToday(tester);
      await visitToday(tester);
      expect(card, findsOneWidget, reason: 'nobody has seen it yet');
      todayList(tester).jumpTo(todayList(tester).maxScrollExtent);
      await tester.pumpAndSettle();
      expect(promoEvents(), ['promo_shown {app: animal_match}']);
      expect((await savedPromo())!['lastShown'], isNotNull);
    });

    testWidgets('it is still there on the next visit, and counts once',
        (tester) async {
      await openWithCard(tester);
      await leaveToday(tester);
      await visitToday(tester);
      expect(card, findsOneWidget);
      expect(promoEvents(), hasLength(1));
    });

    testWidgets('it is the only advertising there', (tester) async {
      await openWithCard(tester);
      expect(find.byType(BannerAdWidget), findsNothing);
    });

    testWidgets('without it there is a banner', (tester) async {
      await openHome(tester);
      AdService().lastFullScreenAd = DateTime(2027);
      await visitToday(tester);
      expect(card, findsNothing);
      expect(find.byType(BannerAdWidget), findsOneWidget);
    });

    testWidgets('the invitation to rate the app goes first', (tester) async {
      await openHome(tester, inviteDue: true);
      await visitToday(tester);
      expect(card, findsNothing);
      expect(promoEvents(), isEmpty);
      expect(await savedPromo(), isNull);
    });

    testWidgets('a family that removed ads does not see it', (tester) async {
      await openHome(tester, adsRemoved: true);
      await visitToday(tester);
      expect(card, findsNothing);
      expect(promoEvents(), isEmpty);
      expect(await savedPromo(), isNull);
    });

    testWidgets('it waits until it is known whether ads were removed',
        (tester) async {
      await openHome(tester, adsRemoved: null);
      await visitToday(tester);
      expect(card, findsNothing);
      expect(await savedPromo(), isNull);
      // The app waits some seconds for the answer of the store.
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('a full-screen ad takes it away', (tester) async {
      await openWithCard(tester);
      await leaveToday(tester);
      AdService().lastFullScreenAd = DateTime(2027);
      await visitToday(tester);
      expect(card, findsNothing);
      expect(find.byType(BannerAdWidget), findsOneWidget);
    });

    testWidgets('a purchase takes it away at once', (tester) async {
      final store = FakePurchaseStore();
      addTearDown(store.close);
      await openWithCard(tester, store: store);
      final purchase =
          tester.element(find.byType(TodayPage)).read<PurchaseProvider>();
      unawaited(purchase.initialize());
      await tester.pump(const Duration(seconds: 2));
      expect(card, findsOneWidget);
      store.emit([ownedPurchase(status: PurchaseStatus.purchased)]);
      await tester.pumpAndSettle();
      expect(purchase.adsRemoved, isTrue);
      expect(card, findsNothing);
    });

    testWidgets('it does not come into a page that was scrolled',
        (tester) async {
      await openHome(tester, height: 480);
      AdService().lastFullScreenAd = DateTime(2027);
      await visitToday(tester);
      todayList(tester).jumpTo(150);
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(find.byType(WeekSheet)).dy;

      navigatorOf(tester).push(
          MaterialPageRoute<void>(builder: (_) => const Text('another')));
      await tester.pumpAndSettle();
      AdService().lastFullScreenAd = null;
      navigatorOf(tester).pop();
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      expect(tester.getTopLeft(find.byType(WeekSheet)).dy, before);
    });
  });

  group('closing', () {
    testWidgets('works at once, without the parent gate', (tester) async {
      await openWithCard(tester);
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
    });

    testWidgets('brings no banner under the finger; the next visit has one',
        (tester) async {
      await openWithCard(tester);
      await tester.tap(closeButton);
      await tester.pumpAndSettle();
      expect(find.byType(BannerAdWidget), findsNothing);

      await leaveToday(tester);
      await visitToday(tester);
      expect(card, findsNothing);
      expect(find.byType(BannerAdWidget), findsOneWidget);
    });

    testWidgets('a finger next to the button does not open the gate',
        (tester) async {
      await openWithCard(tester);
      final button = tester.getRect(closeButton);
      await tester.tapAt(button.centerLeft - const Offset(12, 0));
      await tester.pumpAndSettle();
      expect(find.byType(ParentGateWidget), findsNothing);
      expect(card, findsOneWidget);
    });
  });

  group('the store', () {
    Future<void> tapCard(WidgetTester tester) async {
      await openWithCard(tester);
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
      await openWithCard(tester);
      expect(find.descendant(of: card, matching: find.byType(MatchingPair)),
          findsOneWidget);
    });

    testWidgets('a screen reader can use it', (tester) async {
      final semantics = tester.ensureSemantics();
      await openWithCard(tester);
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
            await visitToday(tester);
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
    test('the card stands on the Today page only', () {
      final users = [
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File && file.path.endsWith('.dart'))
            if (file.readAsStringSync().contains('PromoCard(app:'))
              file.uri.pathSegments.last,
      ];
      expect(users, ['today_page.dart']);
    });
  });
}
