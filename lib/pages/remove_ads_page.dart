import 'package:animal_sounds_flutter/nature/note.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Logs the offer, shows the parent gate and, if it is passed, opens
/// [RemoveAdsPage]. Every entry point to the purchase goes through here.
///
/// [source] is one of: profile, profile_card, home_banner, settings.
Future<void> openRemoveAds(BuildContext context, {required String source}) async {
  AnalyticsService().removeAdsOfferShown(source);
  final passed = await ParentGateWidget.showAsDialog(context);
  if (!passed || !context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => const RemoveAdsPage()),
  );
}

/// Asks the store again what was bought and says what came of it. Finding
/// nothing only reports it, it never takes anything away.
Future<void> restorePurchases(BuildContext context) async {
  final result = await context.read<PurchaseProvider>().restoreManually();
  if (!context.mounted) return;
  final key = switch (result) {
    RestoreResult.restored => 'restore_success',
    RestoreResult.nothingFound => 'restore_nothing_found',
    RestoreResult.failed => 'purchase_failed',
  };
  showNote(context, key.tr(), duration: const Duration(seconds: 4));
}

/// The parent-facing screen for the one-time "remove ads" purchase.
///
/// Renders from [PurchaseProvider]: loading, store unavailable, ready to buy
/// (with the store-localised price), pending, and purchased. Restore is
/// always reachable. It says what the purchase does and nothing that pushes.
class RemoveAdsPage extends StatelessWidget {
  const RemoveAdsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final purchases = context.watch<PurchaseProvider>();
    return PaperPage(
      title: 'remove_ads'.tr(),
      child: PaperScroll(
        width: 480,
        children: [
          PaperSheet(
            seed: 3,
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('remove_ads_title'.tr(),
                    textAlign: TextAlign.center, style: inkText(22)),
                const SizedBox(height: 14),
                for (final key in const [
                  'benefit_no_banners',
                  'benefit_no_interstitials',
                  'benefit_free_rewards',
                ])
                  _Benefit(key.tr()),
              ],
            ),
          ),
          const SizedBox(height: 18),
          PaperSheet(
            seed: 6,
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 14),
            child: Column(children: _buildAction(context, purchases)),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAction(BuildContext context, PurchaseProvider purchases) {
    final restore = TextButton(
      onPressed: () => restorePurchases(context),
      child: Text('restore_purchases'.tr(), textAlign: TextAlign.center),
    );

    if (purchases.adsRemoved) {
      return [
        const Icon(Icons.check_circle_rounded,
            size: 64, color: Tones.leafDark),
        const SizedBox(height: 10),
        Text('ads_removed_thanks'.tr(),
            textAlign: TextAlign.center, style: inkText(18)),
        const SizedBox(height: 10),
        restore,
      ];
    }

    if (purchases.productLoadFailed || !purchases.storeAvailable) {
      return [
        _Words('store_unavailable'.tr()),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: purchases.reloadProduct,
          icon: const Icon(Icons.refresh_rounded),
          label: Text('retry'.tr()),
        ),
        const SizedBox(height: 6),
        restore,
      ];
    }

    final product = purchases.product;
    if (product == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      ];
    }

    final errorKey = purchases.lastErrorKey;
    return [
      FilledButton(
        onPressed: purchases.purchasePending ? null : purchases.buy,
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 56),
          textStyle: inkText(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text('remove_ads'.tr())),
            const Text('  ·  '),
            Text(product.price),
          ],
        ),
      ),
      if (purchases.purchasePending) ...[
        const SizedBox(height: 10),
        _Words('purchase_pending'.tr()),
      ],
      if (errorKey != null) ...[
        const SizedBox(height: 10),
        _Words(errorKey.tr(), color: Tones.berryDark),
      ],
      const SizedBox(height: 12),
      _Words('one_time_note'.tr()),
      const SizedBox(height: 6),
      restore,
    ];
  }
}

class _Words extends StatelessWidget {
  const _Words(this.text, {this.color = KraftPaper.ink});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(text,
      textAlign: TextAlign.center, style: readText(15, color: color));
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                size: 24, color: Tones.leafDark),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: readText(16))),
          ],
        ),
      );
}
