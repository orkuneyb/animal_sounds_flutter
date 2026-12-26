import 'package:animal_sounds_flutter/nature/board_button.dart';
import 'package:animal_sounds_flutter/nature/note.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/widgets/after_rest.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// A reusable, child-friendly button that shows a rewarded ad
/// and delivers a reward upon completion.
///
/// A blue board everywhere, so that a child learns what it means: the signs
/// for a film and a gift, and what the gift is. Handles loading state and
/// error feedback automatically.
///
/// When the parent owns the remove-ads purchase ([PurchaseProvider.adsRemoved])
/// the button keeps its place and size but switches to "premium" mode: a gift
/// icon, a label without the "watch ad" wording, and the reward is granted on
/// tap without any ad.
class RewardedAdButton extends StatefulWidget {
  /// Text describing what reward the user will receive.
  final String rewardDescription;

  /// Called when the user successfully watches the ad and earns the reward.
  /// This button itself may be gone by then, but the page it is on is not.
  final Function(int amount) onRewardEarned;

  /// Called on the tap that opens an ad, before [onAdFinished]. Not called
  /// in premium mode, where no ad is shown.
  final VoidCallback? onAdStarted;

  /// Called once the ad is closed or turned out not to be available, even when
  /// this button is no longer on screen. A reward, if any, comes before it.
  final VoidCallback? onAdFinished;

  /// Stable identifier of where this button lives, for analytics
  /// (e.g. 'quiz_hint'). Never localized.
  final String placement;

  /// Only the signs, for places without room for words.
  final bool compact;

  const RewardedAdButton({
    Key? key,
    required this.rewardDescription,
    required this.placement,
    required this.onRewardEarned,
    this.onAdStarted,
    this.onAdFinished,
    this.compact = false,
  }) : super(key: key);

  /// Translation key of the label shown in premium mode for [placement].
  static String premiumLabelKey(String placement) {
    switch (placement) {
      case 'quiz_hint':
        return 'premium_hint';
      case 'quiz_extra_life':
        return 'premium_extra_life';
      case 'quiz_double_score':
        return 'premium_double_score';
      case 'achievement_hint':
        return 'premium_achievement_hint';
      case 'fun_fact':
        return 'premium_fun_fact';
      default:
        return 'premium_reward';
    }
  }

  @override
  State<RewardedAdButton> createState() => _RewardedAdButtonState();
}

class _RewardedAdButtonState extends State<RewardedAdButton> {
  final AdService _adService = AdService();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Ensure a rewarded ad is loading (never when ads are removed).
    final adsRemoved = context.read<PurchaseProvider>().adsRemoved;
    if (!adsRemoved && !_adService.isRewardedAdReady) {
      _adService.loadRewardedAd();
    }
  }

  void _onTap() {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    // The page may take this button away while the ad plays; the reward must
    // still arrive, for as long as the page itself is open.
    final button = widget;
    final page = ModalRoute.of(context);
    button.onAdStarted?.call();

    _adService.showRewardedAd(
      onReward: (amount) {
        if (mounted) setState(() => _isLoading = false);
        AnalyticsService().rewardedAdWatched(button.placement);
        _thank();
        if (page?.isActive ?? mounted) button.onRewardEarned(amount);
      },
      onAdNotReady: () {
        if (mounted) {
          setState(() => _isLoading = false);
          showNote(context, 'ad_not_ready'.tr(),
              icon: Icons.hourglass_top_rounded);
          // Try loading again for next attempt
          _adService.loadRewardedAd();
        }
        button.onAdFinished?.call();
      },
      onAdDismissed: () {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        button.onAdFinished?.call();
      },
    );
  }

  /// Premium mode: the reward is included in the purchase, no ad.
  void _grantPremium() {
    AnalyticsService().rewardGrantedPremium(widget.placement);
    _thank();
    widget.onRewardEarned(1);
  }

  /// A page that has more to say about the reward does so in place of this.
  void _thank() {
    if (!mounted) return;
    showNote(context, 'ad_reward_received'.tr(),
        icon: Icons.card_giftcard_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final premium = context.watch<PurchaseProvider>().adsRemoved;
    final label = premium
        ? RewardedAdButton.premiumLabelKey(widget.placement).tr()
        : widget.rewardDescription;
    final onTap = premium ? _grantPremium : (_isLoading ? null : _onTap);
    // It may have come up under a finger that meant something else.
    return AfterRest(
      child: widget.compact
          ? Tooltip(
              message: label,
              excludeFromSemantics: true,
              child: Pressable(
                semanticLabel: label,
                onTap: onTap,
                child: Container(
                  width: premium ? Touch.least : 80,
                  height: Touch.least,
                  padding: BoardButton.room,
                  child: Plank(
                    seed: 8,
                    wood: Wood.blue,
                    nails: false,
                    rim: true,
                    padding: EdgeInsets.zero,
                    child: Center(child: _buildSigns(premium)),
                  ),
                ),
              ),
            )
          : BoardButton(
              label: label,
              leading: _buildSigns(premium),
              size: 16,
              lines: 2,
              wide: false,
              // Nothing draws a child to an ad.
              stirs: false,
              wood: Wood.blue,
              seed: 8,
              onTap: onTap,
            ),
    );
  }

  Widget _buildSigns(bool premium) => _isLoading && !premium
      ? const SizedBox.square(
          dimension: 22,
          child: CircularProgressIndicator(
              strokeWidth: 3,
              color: Tones.carved,
              backgroundColor: Colors.transparent),
        )
      : Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!premium) ...[
              const Icon(Icons.play_circle_filled_rounded,
                  color: Tones.carved, size: 24),
              const SizedBox(width: 4),
            ],
            const Icon(Icons.card_giftcard_rounded,
                color: Tones.carved, size: 20),
          ],
        );
}
