import 'package:animal_sounds_flutter/services/sound_stopper.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_units.dart';

class AdService {
  static final AdService _instance = AdService._internal();

  factory AdService() {
    return _instance;
  }

  AdService._internal();

  _AdSlot<InterstitialAd> _interstitial = _AdSlot<InterstitialAd>();
  _AdSlot<RewardedAd> _rewarded = _AdSlot<RewardedAd>();
  int _rewardedAdRetryCount = 0;
  static const int _maxRetryCount = 3;

  bool get isInterstitialAdReady => _interstitial.isReady(clock());
  bool get isRewardedAdReady => _rewarded.isReady(clock());

  /// When an ad last filled the screen in this launch, with a reward or not.
  DateTime? lastFullScreenAd;

  /// True once an ad has filled the screen in this launch.
  bool get fullScreenAdShown => lastFullScreenAd != null;

  /// The current time; tests set it to let a loaded ad grow old.
  @visibleForTesting
  DateTime Function() clock = DateTime.now;

  /// The app is made for children, so every request asks for ads for children
  /// and for G-rated content only (Google Play Families policy).
  static final RequestConfiguration childDirectedConfiguration =
      configurationFor(testPhones);

  @visibleForTesting
  static RequestConfiguration configurationFor(String testPhones) =>
      RequestConfiguration(
        ageRestrictedTreatment: AgeRestrictedTreatment.child,
        maxAdContentRating: MaxAdContentRating.g,
        testDeviceIds: testPhones.isEmpty ? null : testPhones.split(','),
      );

  // -------------------------------------------------------------------------
  // Remove-ads entitlement switches (driven by PurchaseProvider)
  // -------------------------------------------------------------------------

  /// True once the parent owns the remove-ads purchase. Every ad call checks
  /// it and becomes a no-op.
  bool adsDisabled = false;

  /// Answers "are ads removed?" (true = the purchase is owned, no ads).
  /// PurchaseProvider replaces it with its first-launch decision so a
  /// reinstalling parent never sees a banner before the store has answered.
  /// The default (false) means ads are on.
  Future<bool> Function() adsRemovedDecision = () async => false;

  Future<bool>? _adsRemovedFuture;

  /// Awaits the entitlement decision once per launch, then reports whether
  /// ads may be requested right now (true = ads on).
  Future<bool> ensureAdsEnabled() async {
    if (!AdUnits.exist) return false;
    final removed = await (_adsRemovedFuture ??= adsRemovedDecision());
    return !removed && !adsDisabled;
  }

  @visibleForTesting
  void resetEntitlementForTesting() {
    adsDisabled = false;
    adsRemovedDecision = () async => false;
    _adsRemovedFuture = null;
    _initialization = null;
    _interstitial = _AdSlot<InterstitialAd>();
    _rewarded = _AdSlot<RewardedAd>();
    _rewardedAdRetryCount = 0;
    lastFullScreenAd = null;
    clock = DateTime.now;
  }

  Future<void>? _initialization;

  /// Applies [childDirectedConfiguration] and starts the Mobile Ads SDK.
  ///
  /// Safe to call repeatedly; every ad load awaits it so that no request
  /// goes out before the child-directed configuration is in place.
  Future<void> initialize() async {
    if (!await ensureAdsEnabled()) return;
    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    await MobileAds.instance
        .updateRequestConfiguration(childDirectedConfiguration);
    await MobileAds.instance.initialize();
  }

  /// Loads an interstitial. Does nothing while one is loading or waiting to
  /// be shown.
  Future<void> createInterstitialAd() => _interstitial.load(clock(), (slot) async {
        if (!await ensureAdsEnabled()) return false;
        await initialize();
        await InterstitialAd.load(
          adUnitId: AdUnits.interstitial,
          request: const AdRequest(),
          adLoadCallback: InterstitialAdLoadCallback(
            onAdLoaded: (ad) => slot.loaded(ad, clock()),
            onAdFailedToLoad: (error) => slot.failed(),
          ),
        );
        return true;
      });

  /// Shows the loaded interstitial and calls [onAdClosed] when it is gone, or
  /// at once when there is none to show. [onAdShown] tells that one really
  /// came. The next one is asked for by AdBreaks, when it may soon be due.
  void showInterstitialAd({VoidCallback? onAdShown, VoidCallback? onAdClosed}) {
    final ad = adsDisabled ? null : _interstitial.take(clock());
    if (ad == null) {
      onAdClosed?.call();
      return;
    }
    // A failure may be reported twice, by the callback and by [show].
    var finished = false;
    void finish(InterstitialAd ad) {
      if (finished) return;
      finished = true;
      ad.dispose();
      onAdClosed?.call();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        lastFullScreenAd = clock();
        onAdShown?.call();
      },
      onAdDismissedFullScreenContent: finish,
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Interstitial ad failed to show: ${error.message}');
        finish(ad);
      },
    );
    // Nothing may be heard under the ad.
    SoundStopper.stopAll();
    ad.show().catchError((Object error) {
      debugPrint('Interstitial ad was gone: $error');
      finish(ad);
    });
  }

  // -------------------------------------------------------------------------
  // Rewarded Ad
  // -------------------------------------------------------------------------

  /// Loads a rewarded ad. Only the pages that offer one ask for it, when they
  /// open: asked for at every start of the app, most were never shown.
  /// Does nothing while one is loading or waiting to be shown.
  Future<void> loadRewardedAd() => _rewarded.load(clock(), (slot) async {
        if (!await ensureAdsEnabled()) return false;
        await initialize();
        await RewardedAd.load(
          adUnitId: AdUnits.rewarded,
          request: const AdRequest(),
          rewardedAdLoadCallback: RewardedAdLoadCallback(
            onAdLoaded: (ad) {
              slot.loaded(ad, clock());
              _rewardedAdRetryCount = 0;
              debugPrint('Rewarded ad loaded successfully.');
            },
            onAdFailedToLoad: (error) {
              slot.failed();
              debugPrint('Rewarded ad failed to load: ${error.message}');
              _retryLoadRewardedAd();
            },
          ),
        );
        return true;
      });

  /// Retries loading a rewarded ad with exponential backoff.
  void _retryLoadRewardedAd() {
    if (_rewardedAdRetryCount < _maxRetryCount) {
      _rewardedAdRetryCount++;
      final delaySeconds = _rewardedAdRetryCount * 2;
      Future.delayed(Duration(seconds: delaySeconds), () {
        debugPrint(
          'Retrying rewarded ad load (attempt $_rewardedAdRetryCount/$_maxRetryCount)...',
        );
        loadRewardedAd();
      });
    }
  }

  /// Shows a rewarded ad and invokes [onReward] with the reward amount
  /// upon successful completion.
  ///
  /// If the ad is not ready, [onAdNotReady] is called instead.
  void showRewardedAd({
    required Function(int amount) onReward,
    VoidCallback? onAdNotReady,
    VoidCallback? onAdDismissed,
  }) {
    final ad = adsDisabled ? null : _rewarded.take(clock());
    if (ad == null) {
      onAdNotReady?.call();
      return;
    }
    // A failure may be reported twice, by the callback and by [show].
    var finished = false;
    void notShown(RewardedAd ad) {
      if (finished) return;
      finished = true;
      ad.dispose();
      loadRewardedAd();
      onAdNotReady?.call();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => lastFullScreenAd = clock(),
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        // Auto-reload for next use
        loadRewardedAd();
        onAdDismissed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Rewarded ad failed to show: ${error.message}');
        notShown(ad);
      },
    );
    // Nothing may be heard under the ad.
    SoundStopper.stopAll();
    ad.show(
      onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
        debugPrint(
          'User earned reward: ${reward.amount} ${reward.type}',
        );
        onReward(reward.amount.toInt());
      },
    ).catchError((Object error) {
      debugPrint('Rewarded ad was gone: $error');
      notShown(ad);
    });
  }
}

/// Holds the one ad of its kind that is loading or waiting to be shown, so
/// that no second one is requested and none is left behind.
class _AdSlot<T extends Ad> {
  /// Google counts an ad as expired an hour after it was loaded.
  static const Duration _lifetime = Duration(hours: 1);

  T? _ad;
  DateTime? _loadedAt;
  bool _isLoading = false;

  bool isReady(DateTime now) =>
      _ad != null && now.difference(_loadedAt!) < _lifetime;

  /// Runs [request] unless an ad is loading or ready. [request] returns false
  /// when it asked for nothing; otherwise it reports to [loaded] or [failed].
  Future<void> load(
    DateTime now,
    Future<bool> Function(_AdSlot<T> slot) request,
  ) async {
    if (_isLoading || isReady(now)) return;
    _isLoading = true;
    _ad?.dispose();
    _ad = null;
    try {
      if (!await request(this)) _isLoading = false;
    } catch (_) {
      _isLoading = false;
      rethrow;
    }
  }

  void loaded(T ad, DateTime now) {
    _isLoading = false;
    _ad = ad;
    _loadedAt = now;
  }

  void failed() => _isLoading = false;

  /// Hands out the ad to be shown and forgets it; whoever takes it disposes
  /// it. Null when there is none, or only an expired one.
  T? take(DateTime now) {
    if (!isReady(now)) return null;
    final ad = _ad;
    _ad = null;
    return ad;
  }
}
