import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/paper_rows.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/remove_ads_page.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/services/ad_units.dart';
import 'package:animal_sounds_flutter/utils/app_version.dart';
import 'package:animal_sounds_flutter/utils/system_bars.dart';
import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// What the gear on the map opens: the things for grown-ups. The purchase
/// comes first, because this is the only place besides the banner of a page
/// where a parent looks for it.
class GearPage extends StatelessWidget {
  const GearPage({super.key});

  static void _open(BuildContext context, Widget page) => Navigator.push(
      context, MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _openParents(BuildContext context) async {
    final passed = await ParentGateWidget.showAsDialog(context);
    if (passed && context.mounted) _open(context, const ParentDashboardPage());
  }

  Future<void> _showAbout(BuildContext context) async {
    final version = await appVersionLabel();
    if (!context.mounted) return;
    showDialog<void>(
      context: context,
      builder: (_) => SystemBars(
        onDark: true,
        child: AboutDialog(
          applicationName: 'app_name'.tr(),
          applicationVersion: version,
          applicationIcon: const Padding(
            padding: EdgeInsets.all(8),
            child: Icon(Icons.pets_rounded, size: 40, color: Tones.pawDark),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adsRemoved = context.watch<PurchaseProvider>().adsRemoved;
    return PaperPage(
      title: 'rating_invite_label'.tr(),
      child: PaperScroll(children: [
        if (!adsRemoved && AdUnits.exist) ...[
          const _WithoutAds(),
          const SizedBox(height: 18),
        ],
        PaperRows(children: [
          if (adsRemoved)
            PaperRow(
              Icons.check_circle_rounded,
              color: Tones.leafDark,
              title: 'ads_removed_thanks'.tr(),
              onTap: () => _open(context, const RemoveAdsPage()),
            ),
          PaperRow(
            Icons.shield_rounded,
            color: const Color(0xFF1F5F96),
            title: 'parent_dashboard'.tr(),
            onTap: () => _openParents(context),
          ),
          PaperRow(
            Icons.tune_rounded,
            title: 'settings'.tr(),
            onTap: () => _open(context, const SettingsPage()),
          ),
          PaperRow(
            Icons.graphic_eq_rounded,
            color: Tones.pawDark,
            title: 'sound_credits'.tr(),
            onTap: () => _open(context, const CreditsPage()),
          ),
          PaperRow(
            Icons.info_rounded,
            color: Tones.plankDark,
            title: 'about_app'.tr(),
            onTap: () => _showAbout(context),
          ),
        ]),
      ]),
    );
  }
}

/// Tells a parent what the purchase does. Behind the button comes the gate.
class _WithoutAds extends StatelessWidget {
  const _WithoutAds();

  @override
  Widget build(BuildContext context) => PaperSheet(
        seed: 4,
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('promo_title'.tr(), style: inkText(19)),
            const SizedBox(height: 6),
            Text('promo_body'.tr(), style: readText(15)),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.icon(
                onPressed: () => openRemoveAds(context, source: 'profile_card'),
                icon: const Icon(Icons.block_rounded, size: 20),
                label: Text('remove_ads'.tr()),
              ),
            ),
          ],
        ),
      );
}
