import 'dart:convert';

import 'package:animal_sounds_flutter/models/promoted_app.dart';
import 'package:animal_sounds_flutter/providers/promo_provider.dart';
import 'package:animal_sounds_flutter/providers/rating_invite_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const match = PromotedApp.animalMatch;
const vehicles = PromotedApp.vehicleSounds;

/// A parent has rated the app: no invitation is due that would go first.
Map<String, Object> rated({int daysOpened = 3}) => {
      'rating_invite': jsonEncode({'daysOpened': daysOpened, 'closed': true}),
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final start = DateTime(2027, 1, 1, 10);
  late DateTime now;
  late PromoProvider promo;
  late RatingInviteProvider invite;
    /// Name and parameters.
  late List<String> events;

  void day(int number, {int minutes = 0}) =>
      now = start.add(Duration(days: number - 1, minutes: minutes));

  /// Starts the app again; what was saved stays.
  Future<void> launch({List<PromotedApp>? apps}) async {
    AdService().lastFullScreenAd = null;
    invite = RatingInviteProvider(clock: () => now);
    promo = PromoProvider(clock: () => now, apps: apps);
    await pumpEventQueue();
  }

  /// The Today page is looked at. Returns the app on the card, or null.
  PromotedApp? explore({bool withAds = true}) {
    promo.pageAppears(withAds: withAds);
    promo.seen();
    return promo.open;
  }

  /// A new launch on day [number], and the Today page in it.
  Future<PromotedApp?> visit(int number,
      {int minutes = 0, List<PromotedApp>? apps}) async {
    day(number, minutes: minutes);
    await launch(apps: apps);
    return explore();
  }

  /// A finished game and a look at the Today page. True if invited.
  bool finishAndReturn() {
    invite.finishedSomething();
    invite.pageAppears(RatingInvitePlace.today);
    invite.seen();
    return invite.isOpenAt(RatingInvitePlace.today);
  }

  /// Opens the app on [count] days, without the Today page.
  Future<void> openOnDays(int count) async {
    for (var number = 1; number <= count; number++) {
      day(number);
      await launch();
    }
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    now = start;
    events = [];
    AnalyticsService()
        .setBackend((name, parameters) async => events.add('$name $parameters'));
  });

  tearDown(() {
    AnalyticsService().setBackend(null);
    AdService().resetEntitlementForTesting();
    debugDefaultTargetPlatformOverride = null;
  });

  group('the apps', () {
    test('only Animal Match is shown for now', () {
      expect(PromotedApp.active, [match]);
      expect(match.package, 'com.devork.animalmatch');
      expect(vehicles.package, 'com.devork.vehiclesounds');
    });

    test('are only those that are made for children', () {
      expect(PromotedApp.values, [match, vehicles]);
    });
  });

  group('first card', () {
    setUp(() => SharedPreferences.setMockInitialValues(rated(daysOpened: 0)));

    test('not on the second day', () async {
      await openOnDays(2);
      expect(explore(), isNull);
      expect(events, isEmpty);
    });

    test('on the third day', () async {
      await openOnDays(3);
      expect(explore(), match);
      expect(events, ['promo_shown {app: animal_match}']);
    });

    test('three launches on one day are one day', () async {
      for (var minutes = 0; minutes < 3; minutes++) {
        expect(await visit(1, minutes: minutes), isNull);
      }
    });

    test('a third day that begins while the app is open counts', () async {
      await openOnDays(2);
      day(3);
      expect(explore(), match);
    });

    test('families that had the app before need no new days', () async {
      SharedPreferences.setMockInitialValues({
        'stats_app_opens': 5,
        'review_last_prompt':
            start.subtract(const Duration(days: 10)).millisecondsSinceEpoch,
      });
      expect(await visit(1), match);
    });

    test('not before the saved data was read', () {
      SharedPreferences.setMockInitialValues(rated());
      invite = RatingInviteProvider(clock: () => now);
      promo = PromoProvider(clock: () => now);
      expect(explore(), isNull);
    });

    test('not on a phone without the Play Store', () async {
      await openOnDays(3);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(explore(), isNull);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('the next card', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues(rated());
      expect(await visit(1), match);
      events.clear();
    });

    test('stays the same one while the app is open', () {
      expect(explore(), match);
      expect(events, isEmpty);
    });

    test('comes after 14 days, not a minute earlier', () async {
      expect(await visit(2), isNull);
      expect(await visit(15, minutes: -1), isNull);
      expect(await visit(15), match);
      expect(await visit(29, minutes: -1), isNull);
      expect(await visit(29), match);
    });

    test('comes 45 days after the card was closed', () async {
      day(2);
      promo.close();
      expect(promo.open, isNull);
      expect(events, ['promo_action {app: animal_match, action: close}']);
      expect(explore(), isNull);
      expect(await visit(16), isNull);
      expect(await visit(47, minutes: -1), isNull);
      expect(await visit(47), match);
      // Shown but not closed this time: the usual distance again.
      expect(await visit(61), match);
    });

    test('never comes for an app whose store page was opened', () async {
      promo.storeOpened();
      expect(promo.open, isNull);
      expect(events, ['promo_action {app: animal_match, action: open}']);
      events.clear();
      for (final number in [2, 15, 46, 400, 4000]) {
        expect(await visit(number), isNull);
      }
      expect(events, isEmpty);
    });

    test('does not come while the clock is turned back', () async {
      expect(await visit(-400), isNull);
      expect(await visit(-4), isNull);
      expect(await visit(15), match);
    });

    test('a clock turned back before closing makes no wait shorter', () async {
      day(-100);
      promo.close();
      expect(await visit(2), isNull);
      expect(await visit(14), isNull);
    });
  });

  group('no card', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues(rated());
      day(1);
      await launch();
    });

    Future<void> nothingSaved() async {
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('promo_card'), isNull);
      expect(events, isEmpty);
    }

    test('for a family that removed ads', () async {
      expect(explore(withAds: false), isNull);
      await nothingSaved();
    });

    test('any more once ads were removed', () {
      expect(explore(), match);
      expect(explore(withAds: false), isNull);
    });

    test('in a launch with a full-screen ad', () async {
      AdService().lastFullScreenAd = DateTime(2027);
      expect(explore(), isNull);
      await nothingSaved();
      expect(await visit(1, minutes: 5), match);
    });

    test('any more after a full-screen ad', () {
      expect(explore(), match);
      AdService().lastFullScreenAd = DateTime(2027);
      expect(explore(), isNull);
    });

    test('as shown, while it was not seen; it stays for the next visit',
        () async {
      promo.pageAppears(withAds: true);
      expect(promo.open, match);
      await nothingSaved();
      expect(explore(), match);
      expect(events, hasLength(1));
      promo.seen();
      expect(events, hasLength(1));
    });

    test('if there is no app', () async {
      await launch(apps: []);
      expect(explore(), isNull);
      await nothingSaved();
    });
  });

  group('two apps', () {
    const both = [match, vehicles];

    setUp(() => SharedPreferences.setMockInitialValues(rated()));

    test('take turns, 14 days apart', () async {
      expect(await visit(1, apps: both), match);
      expect(await visit(2, apps: both), isNull);
      expect(await visit(15, apps: both), vehicles);
      expect(await visit(29, apps: both), match);
      expect(await visit(43, apps: both), vehicles);
    });

    test('one that was closed or opened leaves its turns to the other',
        () async {
      expect(await visit(1, apps: both), match);
      promo.close();
      expect(await visit(14, apps: both), isNull);
      expect(await visit(15, apps: both), vehicles);
      promo.storeOpened();
      expect(await visit(29, apps: both), isNull);
      expect(await visit(46, apps: both), match);
      expect(await visit(60, apps: both), match);
    });
  });

  group('the invitation to rate the app', () {
    setUp(() => SharedPreferences.setMockInitialValues({'stats_app_opens': 5}));

    test('goes first when both are due', () async {
      for (final number in [1, 2, 30]) {
        expect(await visit(number), isNull);
      }
      expect(events, isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('promo_card'), isNull);

      expect(finishAndReturn(), isTrue);
      expect(await visit(33), match);
    });

    test('goes first on the third day of a new family', () async {
      SharedPreferences.setMockInitialValues({});
      await openOnDays(3);
      expect(explore(), isNull);
      expect(finishAndReturn(), isTrue);
      expect(await visit(6, minutes: -1), isNull);
      expect(await visit(6), match);
    });

    test('keeps the card away for three days', () async {
      day(1);
      await launch();
      expect(finishAndReturn(), isTrue);
      expect(explore(), isNull);
      expect(await visit(4, minutes: -1), isNull);
      expect(await visit(4), match);
    });

    test('counts from its answer', () async {
      day(1);
      await launch();
      expect(finishAndReturn(), isTrue);
      day(2);
      invite.postpone();
      expect(await visit(4), isNull);
      expect(await visit(5), match);
    });

    test('makes way for good once "Rate" was chosen', () async {
      day(1);
      await launch();
      expect(finishAndReturn(), isTrue);
      invite.closeForGood();
      expect(await visit(4, minutes: -1), isNull);
      for (final number in [4, 18, 32, 400]) {
        expect(await visit(number), match);
      }
    });

    test('goes first again when its waiting time is over', () async {
      day(1);
      await launch();
      expect(finishAndReturn(), isTrue);
      expect(await visit(4), match);
      // The invitation is due from day 15 on, the card from day 18 on.
      expect(await visit(18), isNull);
      expect(finishAndReturn(), isTrue);
      expect(await visit(21), match);
    });

    test('Google\'s review card of older versions counts as one', () async {
      day(1);
      SharedPreferences.setMockInitialValues({
        'stats_app_opens': 5,
        'review_last_prompt': now.millisecondsSinceEpoch,
      });
      expect(await visit(2), isNull);
      expect(await visit(4), match);
    });
  });

  group('the card keeps the invitation away', () {
    // The invitation is due again from day 3 on.
    setUp(() => SharedPreferences.setMockInitialValues({
          'rating_invite': jsonEncode({
            'daysOpened': 3,
            'timesShown': 1,
            'lastShown': start
                .subtract(const Duration(days: 12))
                .toUtc()
                .toIso8601String(),
            'waitDays': 14,
          }),
        }));

    test('for three days', () async {
      expect(await visit(2), match);
      events.clear();
      day(3);
      await launch();
      expect(finishAndReturn(), isFalse);
      day(5, minutes: -1);
      await launch();
      expect(finishAndReturn(), isFalse);
      expect(events, isEmpty);
      day(5);
      await launch();
      expect(finishAndReturn(), isTrue);
    });

    test('for three days after it was closed or the store opened', () async {
      final saved = (await SharedPreferences.getInstance())
          .getString('rating_invite')!;
      for (final answer in [() => promo.close(), () => promo.storeOpened()]) {
        SharedPreferences.setMockInitialValues({'rating_invite': saved});
        expect(await visit(2), match);
        day(3);
        answer();
        day(5);
        await launch();
        expect(finishAndReturn(), isFalse);
        day(6);
        await launch();
        expect(finishAndReturn(), isTrue);
      }
    });

    test('but the heard sounds still count then', () async {
      expect(await visit(2), match);
      for (var i = 0; i < RatingInviteProvider.soundsNeeded; i++) {
        invite.heardSound();
      }
      day(3);
      invite.pageAppears(RatingInvitePlace.today);
      expect(invite.isOpenAt(RatingInvitePlace.today), isFalse);
      day(5);
      invite.pageAppears(RatingInvitePlace.today);
      expect(invite.isOpenAt(RatingInvitePlace.today), isTrue);
    });
  });

  test('the date is saved when the card is seen', () async {
    SharedPreferences.setMockInitialValues(rated());
    expect(await visit(1), match);
    final prefs = await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString('promo_card')!), {
      'animal_match': {
        'lastShown': now.toUtc().toIso8601String(),
        'closedAt': null,
        'opened': false,
      },
    });
  });
}
