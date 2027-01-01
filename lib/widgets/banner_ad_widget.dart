import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';

import '../providers/purchase_provider.dart';
import '../services/ad_service.dart';
import '../services/ad_units.dart';

/// The banner of every page that shows one.
///
/// Collapses to nothing while no ad is loaded (unless [reserveSpace] is set),
/// and never requests an ad when
/// the parent owns the remove-ads purchase ([PurchaseProvider.adsRemoved]).
///
/// A banner that fails to load is asked for again after each of [retryDelays],
/// but only while it could be seen: its page is on top, its tab is open and
/// the app is in front. A loaded banner is never asked for again: AdMob
/// refreshes it.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({Key? key, this.reserveSpace = false}) : super(key: key);

  /// Keeps the banner's height free while ads are on, even before an ad has
  /// loaded, so content below never jumps under a child's finger.
  final bool reserveSpace;

  /// Waits before the next attempts after a failure. Then the banner stays
  /// away until its page is opened again.
  static const List<Duration> retryDelays = [
    Duration(seconds: 30),
    Duration(seconds: 60),
    Duration(seconds: 120),
  ];

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget>
    with WidgetsBindingObserver {
  BannerAd? _bannerAd;
  bool _isBannerAdReady = false;
  Timer? _retryTimer;
  int _retries = 0;

  /// The wait is over, but nobody could see the banner yet.
  bool _retryDue = false;
  bool _pageVisible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!context.read<PurchaseProvider>().adsRemoved) {
      _loadBannerAd();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final onTop = ModalRoute.isCurrentOf(context) ?? true;
    // The main page keeps the tabs that are not open alive, but hidden.
    final tabOpen = Visibility.of(context);
    _pageVisible = onTop && tabOpen;
    _retryIfVisible();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _retryIfVisible();

  Future<void> _loadBannerAd() async {
    final ads = AdService();
    // Waits for the entitlement decision on first launch; false when the
    // purchase is owned.
    if (!await ads.ensureAdsEnabled()) return;
    await ads.initialize();
    if (!mounted) return;

    _bannerAd = BannerAd(
      adUnitId: AdUnits.banner,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) {
            setState(() {
              _isBannerAdReady = true;
            });
          }
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner ad failed to load: ${error.message}');
          // Only the refresh failed: the ad stays, and AdMob asks again.
          if (_isBannerAdReady) return;
          ad.dispose();
          _bannerAd = null;
          _waitForRetry();
        },
      ),
    );

    _bannerAd?.load();
  }

  void _waitForRetry() {
    if (!mounted || _retries == BannerAdWidget.retryDelays.length) return;
    _retryTimer = Timer(BannerAdWidget.retryDelays[_retries++], () {
      _retryDue = true;
      _retryIfVisible();
    });
  }

  void _retryIfVisible() {
    final state = WidgetsBinding.instance.lifecycleState;
    final appInFront = state == null || state == AppLifecycleState.resumed;
    if (!_retryDue || !_pageVisible || !appInFront) return;
    _retryDue = false;
    // Asks for nothing if ads were removed in the meantime.
    _loadBannerAd();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _retryTimer?.cancel();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adsRemoved = context.watch<PurchaseProvider>().adsRemoved;
    final ad = _bannerAd;
    if (adsRemoved || !AdUnits.exist) return const SizedBox.shrink();
    if (!_isBannerAdReady || ad == null) {
      return widget.reserveSpace
          ? SizedBox(height: AdSize.banner.height.toDouble())
          : const SizedBox.shrink();
    }
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}
