import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<(String, Map<String, Object>?)> captured;

  setUp(() {
    captured = [];
    AnalyticsService().setBackend((name, params) async {
      captured.add((name, params));
    });
  });

  tearDown(() => AnalyticsService().setBackend(null));

  test('forwards events to the backend', () {
    AnalyticsService().logEvent('sound_played', {'animal': 'lion'});

    expect(captured.single.$1, 'sound_played');
    expect(captured.single.$2, {'animal': 'lion'});
  });

  test('named helpers use the event names from the spec', () {
    final service = AnalyticsService();
    service.soundPlayed('cow');
    service.dailyDiscoveryCompleted(3);
    service.quizCompleted(4);
    service.soundGameOver(7);
    service.reminderOfferShown();
    service.reminderOfferAccepted();
    service.reminderOfferDeclined();
    service.notificationPermission(true);
    service.rewardedAdWatched('quiz_hint');
    service.parentDashboardOpened();
    service.ratingInviteShown(2);
    service.ratingInviteAction('later');
    service.shareTapped();
    service.moreAppsTapped('animal_match');
    service.removeAdsOfferShown('profile');
    service.removeAdsPurchaseStarted();
    service.removeAdsPurchased();
    service.removeAdsRestored();
    service.removeAdsPurchaseFailed('BillingResponse.userCanceled');
    service.rewardGrantedPremium('quiz_hint');

    expect(captured.map((e) => e.$1).toList(), [
      'sound_played',
      'daily_discovery_completed',
      'quiz_completed',
      'sound_game_over',
      'reminder_offer_shown',
      'reminder_offer_accepted',
      'reminder_offer_declined',
      'notification_permission',
      'rewarded_ad_watched',
      'parent_dashboard_opened',
      'rating_invite_shown',
      'rating_invite_action',
      'share_tapped',
      'more_apps_tapped',
      'remove_ads_offer_shown',
      'remove_ads_purchase_started',
      'remove_ads_purchased',
      'remove_ads_restored',
      'remove_ads_purchase_failed',
      'reward_granted_premium',
    ]);
    expect(captured[1].$2, {'streak': 3});
    expect(captured[7].$2, {'granted': 1});
    expect(captured[10].$2, {'count': 2});
    expect(captured[11].$2, {'action': 'later'});
  });

  test('a throwing backend does not propagate', () async {
    AnalyticsService().setBackend((_, _) => Future.error(StateError('down')));

    expect(() => AnalyticsService().logEvent('sound_played'), returnsNormally);
    await Future<void>.delayed(Duration.zero); // let the error surface if it was going to
  });

  test('without a backend events are dropped silently', () {
    AnalyticsService().setBackend(null);

    expect(() => AnalyticsService().logEvent('sound_played'), returnsNormally);
    expect(captured, isEmpty);
  });
}
