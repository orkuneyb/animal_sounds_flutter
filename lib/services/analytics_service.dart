import 'package:flutter/foundation.dart';

/// Sends one event to whatever analytics backend is plugged in.
typedef AnalyticsBackend = Future<void> Function(
  String name,
  Map<String, Object>? parameters,
);

/// Single entry point for product analytics.
///
/// The backend is injected (see `main.dart`) so the app, and every test,
/// runs without Firebase. Calls are fire-and-forget and never throw.
/// Parameters are limited to strings and numbers; booleans are sent as 1/0
/// because Firebase Analytics does not accept bool parameters.
class AnalyticsService {
  AnalyticsService._();

  static final AnalyticsService _instance = AnalyticsService._();

  factory AnalyticsService() => _instance;

  AnalyticsBackend? _backend;

  void setBackend(AnalyticsBackend? backend) => _backend = backend;

  void logEvent(String name, [Map<String, Object>? parameters]) {
    final backend = _backend;
    if (backend == null) return;
    try {
      backend(name, parameters).catchError((Object error) {
        debugPrint('Analytics event "$name" failed: $error');
      });
    } catch (error) {
      debugPrint('Analytics event "$name" failed: $error');
    }
  }

  // --- Named events (keep in sync with the spec's event table) ---

  void soundPlayed(String animal) => logEvent('sound_played', {'animal': animal});

  void dailyDiscoveryCompleted(int streak) =>
      logEvent('daily_discovery_completed', {'streak': streak});

  void quizCompleted(int score) => logEvent('quiz_completed', {'score': score});

  void soundGameOver(int score) => logEvent('sound_game_over', {'score': score});

  void reminderOfferShown() => logEvent('reminder_offer_shown');

  void reminderOfferAccepted() => logEvent('reminder_offer_accepted');

  void reminderOfferDeclined() => logEvent('reminder_offer_declined');

  void notificationPermission(bool granted) =>
      logEvent('notification_permission', {'granted': granted ? 1 : 0});

  void rewardedAdWatched(String placement) =>
      logEvent('rewarded_ad_watched', {'placement': placement});

  void parentDashboardOpened() => logEvent('parent_dashboard_opened');

  /// The invitation to rate the app was shown for the [count]th time.
  void ratingInviteShown(int count) =>
      logEvent('rating_invite_shown', {'count': count});

  /// [action] is one of: rate (the store page was opened), later.
  void ratingInviteAction(String action) =>
      logEvent('rating_invite_action', {'action': action});

  void shareTapped() => logEvent('share_tapped');

  /// The store page of another app of ours was opened, e.g. animal_match.
  void moreAppsTapped(String app) => logEvent('more_apps_tapped', {'app': app});

  /// The promo card on the Explore tab showed [app], e.g. animal_match.
  void promoShown(String app) => logEvent('promo_shown', {'app': app});

  /// [action] is one of: open (the store page was opened), close.
  void promoAction(String app, String action) =>
      logEvent('promo_action', {'app': app, 'action': action});

  // --- Remove ads (one-time purchase) ---

  /// [source] is one of: profile, profile_card, home_banner, settings.
  void removeAdsOfferShown(String source) =>
      logEvent('remove_ads_offer_shown', {'source': source});

  void removeAdsPurchaseStarted() => logEvent('remove_ads_purchase_started');

  void removeAdsPurchased() => logEvent('remove_ads_purchased');

  void removeAdsRestored() => logEvent('remove_ads_restored');

  void removeAdsPurchaseFailed(String code) =>
      logEvent('remove_ads_purchase_failed', {'code': code});

  /// A rewarded-video perk granted for free because ads are removed.
  void rewardGrantedPremium(String placement) =>
      logEvent('reward_granted_premium', {'placement': placement});
}
