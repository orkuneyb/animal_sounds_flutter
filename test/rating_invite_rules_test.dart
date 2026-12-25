import 'dart:convert';

import 'package:animal_sounds_flutter/providers/rating_invite_provider.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const home = RatingInvitePlace.today;
const dashboard = RatingInvitePlace.parentDashboard;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final start = DateTime(2027, 1, 1, 10);
  late DateTime now;
  late RatingInviteProvider invite;
  late List<(String, Map<String, Object>?)> events;

  void day(int number) => now = start.add(Duration(days: number - 1));

  /// Starts the app again; what was saved stays.
  Future<void> launch() async {
    AdService().lastFullScreenAd = null;
    invite = RatingInviteProvider(clock: () => now);
    await pumpEventQueue();
  }

  Future<Map<String, dynamic>> saved() async {
    final prefs = await SharedPreferences.getInstance();
    return jsonDecode(prefs.getString('rating_invite')!)
        as Map<String, dynamic>;
  }

  /// A finished game and a look at the Today page. True if invited.
  bool finishAndReturn() {
    invite.finishedSomething();
    invite.pageAppears(home);
    invite.seen();
    return invite.isOpenAt(home);
  }

  /// Opens the app on [count] days, starting with [start].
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
        .setBackend((name, parameters) async => events.add((name, parameters)));
  });

  tearDown(() {
    AnalyticsService().setBackend(null);
    AdService().resetEntitlementForTesting();
    debugDefaultTargetPlatformOverride = null;
  });

  group('first invitation', () {
    test('not on the second day', () async {
      await openOnDays(2);
      expect(finishAndReturn(), isFalse);
    });

    test('on the third day after a finished game', () async {
      await openOnDays(3);
      expect(finishAndReturn(), isTrue);
    });

    test('not on the third day without a finished game', () async {
      await openOnDays(3);
      invite.pageAppears(home);
      expect(invite.isOpenAt(home), isFalse);
    });

    test('ten launches on one day are one day', () async {
      for (var i = 0; i < 10; i++) {
        await launch();
      }
      expect(finishAndReturn(), isFalse);
      expect((await saved())['daysOpened'], 1);
    });

    test('an app that is never closed counts its days as well', () async {
      await launch();
      day(2);
      expect(finishAndReturn(), isFalse);
      day(3);
      expect(finishAndReturn(), isTrue);
    });

    test('a finished game counts for one return only', () async {
      await openOnDays(2);
      expect(finishAndReturn(), isFalse);
      day(3);
      invite.pageAppears(home);
      expect(invite.isOpenAt(home), isFalse);
    });

    test('a finished game is forgotten when the app closes', () async {
      await openOnDays(3);
      invite.finishedSomething();
      await launch();
      invite.pageAppears(home);
      expect(invite.isOpenAt(home), isFalse);
      expect(finishAndReturn(), isTrue);
    });

    test('the parent dashboard is a good moment by itself', () async {
      await openOnDays(3);
      invite.pageAppears(dashboard);
      expect(invite.isOpenAt(dashboard), isTrue);
      expect(invite.isOpenAt(home), isFalse);
    });

    test('only on Android, where the app has a store page', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await openOnDays(3);
      expect(finishAndReturn(), isFalse);
    });
  });

  group('heard sounds', () {
    /// Hears [count] sounds and looks at the Today page. True if invited.
    bool hearAndReturn(int count) {
      for (var i = 0; i < count; i++) {
        invite.heardSound();
      }
      invite.pageAppears(home);
      invite.seen();
      return invite.isOpenAt(home);
    }

    test('four bring no invitation, the fifth does', () async {
      await openOnDays(3);
      expect(hearAndReturn(4), isFalse);
      expect(hearAndReturn(1), isTrue);
    });

    test('not on the second day', () async {
      await openOnDays(2);
      expect(hearAndReturn(20), isFalse);
    });

    test('of the launch before do not count', () async {
      await openOnDays(3);
      expect(hearAndReturn(4), isFalse);
      await launch();
      expect(hearAndReturn(4), isFalse);
    });

    test('bring none in a launch with a full-screen ad', () async {
      await openOnDays(3);
      AdService().lastFullScreenAd = DateTime(2027);
      expect(hearAndReturn(15), isFalse);
      expect((await saved())['timesShown'], 0);
    });

  });

  group('waiting time', () {
    test('14, 30, 60, then always 90 days after "Later"', () async {
      await openOnDays(3);
      for (final wait in [14, 30, 60, 90, 90]) {
        expect(finishAndReturn(), isTrue, reason: 'before the wait of $wait');
        invite.postpone();
        expect(invite.isOpenAt(home), isFalse);
        final answered = now;

        now = answered.add(Duration(days: wait - 1));
        await launch();
        expect(finishAndReturn(), isFalse, reason: 'day ${wait - 1} of $wait');

        now = answered.add(Duration(days: wait));
        await launch();
      }
    });

    test('an invitation without an answer counts as "Later"', () async {
      await openOnDays(3);
      expect(finishAndReturn(), isTrue);
      final shown = now;

      now = shown.add(const Duration(days: 13));
      await launch();
      expect(finishAndReturn(), isFalse);
      now = shown.add(const Duration(days: 14));
      await launch();
      expect(finishAndReturn(), isTrue);
    });

    test('starts at the answer, not at the showing', () async {
      await openOnDays(3);
      expect(finishAndReturn(), isTrue);
      now = now.add(const Duration(days: 10));
      invite.postpone();

      now = now.add(const Duration(days: 13));
      await launch();
      expect(finishAndReturn(), isFalse);
    });

    test('no invitation a year after the store was opened', () async {
      await openOnDays(3);
      expect(finishAndReturn(), isTrue);
      invite.closeForGood();
      expect(invite.isOpenAt(home), isFalse);

      now = now.add(const Duration(days: 365));
      await launch();
      expect(finishAndReturn(), isFalse);
      invite.pageAppears(dashboard);
      expect(invite.isOpenAt(dashboard), isFalse);
    });

    test('a clock turned back brings no invitation and keeps the wait',
        () async {
      await openOnDays(3);
      expect(finishAndReturn(), isTrue);
      invite.postpone();
      final answered = now;

      for (final back in [1, 30, 400]) {
        now = answered.subtract(Duration(days: back));
        await launch();
        expect(finishAndReturn(), isFalse, reason: '$back days back');
      }
      now = answered.add(const Duration(days: 13));
      await launch();
      expect(finishAndReturn(), isFalse);
      now = answered.add(const Duration(days: 14));
      await launch();
      expect(finishAndReturn(), isTrue);
    });

    test('a clock turned back and forth counts no day twice', () async {
      for (final number in [2, 1, 2, 1, 2]) {
        day(number);
        await launch();
      }
      expect((await saved())['daysOpened'], 1);
    });
  });

  group('one launch', () {
    test('brings one invitation at most', () async {
      await openOnDays(3);
      expect(finishAndReturn(), isTrue);
      invite.postpone();

      now = now.add(const Duration(days: 20));
      expect(finishAndReturn(), isFalse);
      invite.pageAppears(dashboard);
      expect(invite.isOpenAt(dashboard), isFalse);
    });

    test('shows it on one page, not on two', () async {
      await openOnDays(3);
      expect(finishAndReturn(), isTrue);
      invite.pageAppears(dashboard);
      invite.seen();
      expect(invite.isOpenAt(dashboard), isFalse);
      expect(invite.isOpenAt(home), isTrue);
      expect((await saved())['timesShown'], 1);
    });

    test('with a full-screen ad brings none', () async {
      await openOnDays(3);
      AdService().lastFullScreenAd = DateTime(2027);
      expect(finishAndReturn(), isFalse);
      invite.pageAppears(dashboard);
      expect(invite.isOpenAt(dashboard), isFalse);
      expect((await saved())['timesShown'], 0);

      await launch();
      expect(finishAndReturn(), isTrue);
    });

    test('takes the invitation away after a full-screen ad', () async {
      await openOnDays(3);
      expect(finishAndReturn(), isTrue);
      AdService().lastFullScreenAd = DateTime(2027);
      invite.pageAppears(home);
      expect(invite.isOpenAt(home), isFalse);
    });
  });

  group('at the end of a page, not seen', () {
    /// The invitation stands on the Today page, below the edge of the screen.
    Future<void> stand() async {
      await openOnDays(3);
      invite.finishedSomething();
      invite.pageAppears(home);
      expect(invite.isOpenAt(home), isTrue);
    }

    test('nothing is counted', () async {
      await stand();
      expect((await saved())['timesShown'], 0);
      expect((await saved())['lastShown'], isNull);
      expect(events, isEmpty);
    });

    test('it is still there at the next visit', () async {
      await stand();
      invite.pageAppears(home);
      expect(invite.isOpenAt(home), isTrue);
    });

    test('the next launch may bring it', () async {
      await stand();
      await launch();
      expect(finishAndReturn(), isTrue);
      expect((await saved())['timesShown'], 1);
    });

    test('it may stand in the parent dashboard instead', () async {
      await stand();
      invite.pageAppears(dashboard);
      expect(invite.isOpenAt(dashboard), isTrue);
      expect(invite.isOpenAt(home), isFalse);
    });

    test('once seen, it is counted once', () async {
      await stand();
      invite.seen();
      invite.seen();
      expect((await saved())['timesShown'], 1);
      expect(events, hasLength(1));
    });

    test('an answer counts as seen', () async {
      await stand();
      invite.postpone();
      expect((await saved())['timesShown'], 1);
      expect((await saved())['waitDays'], 14);
    });
  });

  group('saving', () {
    test('the date is saved as soon as it was seen', () async {
      await openOnDays(3);
      final prefs = await SharedPreferences.getInstance();
      invite.finishedSomething();
      invite.pageAppears(home);
      invite.seen();
      // Reads the storage itself; no frame was drawn since the decision.
      await prefs.reload();
      final record =
          jsonDecode(prefs.getString('rating_invite')!) as Map<String, dynamic>;
      expect(record['timesShown'], 1);
      expect(DateTime.parse(record['lastShown'] as String), now.toUtc());
      expect(invite.lastShown, now);
    });

    test('closing the app under the invitation does not bring it again',
        () async {
      await openOnDays(3);
      expect(finishAndReturn(), isTrue);
      await launch();
      expect(finishAndReturn(), isFalse);
    });

    test('nothing is decided before the record is loaded', () {
      invite = RatingInviteProvider(clock: () => now);
      expect(finishAndReturn(), isFalse);
    });
  });

  group('phones that had an older version', () {
    test('five openings stand for the three days', () async {
      SharedPreferences.setMockInitialValues({'stats_app_opens': 5});
      await launch();
      expect(finishAndReturn(), isTrue);
    });

    test('four openings do not', () async {
      SharedPreferences.setMockInitialValues({'stats_app_opens': 4});
      // As at app start: this launch is counted right away, too.
      final stats = UsageStatsProvider();
      invite = RatingInviteProvider(clock: () => now);
      stats.incrementAppOpens();
      await pumpEventQueue();
      expect(stats.appOpens, 5);
      expect(finishAndReturn(), isFalse);
      expect((await saved())['daysOpened'], 1);
    });

    test('five openings of the new version do not replace the days', () async {
      for (var i = 0; i < 6; i++) {
        final prefs = await SharedPreferences.getInstance();
        await launch();
        await prefs.setInt('stats_app_opens', i + 1);
      }
      expect(finishAndReturn(), isFalse);
    });

    test('a reset of the statistics takes nothing back', () async {
      SharedPreferences.setMockInitialValues({'stats_app_opens': 50});
      await launch();
      final stats = UsageStatsProvider();
      await stats.resetAll();
      await launch();
      expect(finishAndReturn(), isTrue);
    });

    test('30 days after Google\'s review card, then the usual waits', () async {
      final asked = start.subtract(const Duration(days: 10));
      SharedPreferences.setMockInitialValues({
        'stats_app_opens': 50,
        'review_last_prompt': asked.millisecondsSinceEpoch,
      });
      await launch();
      expect(finishAndReturn(), isFalse);

      now = asked.add(const Duration(days: 29));
      await launch();
      expect(finishAndReturn(), isFalse);

      now = asked.add(const Duration(days: 30));
      await launch();
      expect(finishAndReturn(), isTrue);
      expect(events.last.$1, 'rating_invite_shown');
      expect(events.last.$2, {'count': 2});

      // The card was the first showing, this one the second.
      final shown = now;
      now = shown.add(const Duration(days: 29));
      await launch();
      expect(finishAndReturn(), isFalse);
      now = shown.add(const Duration(days: 30));
      await launch();
      expect(finishAndReturn(), isTrue);
    });
  });
}
