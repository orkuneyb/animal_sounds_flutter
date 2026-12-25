import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/nature/wooden_header.dart';
import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/remove_ads_page.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/utils/app_version.dart';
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
    showAboutDialog(
      context: context,
      applicationName: 'app_name'.tr(),
      applicationVersion: version,
      applicationIcon: const Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.pets_rounded, size: 40, color: Tones.pawDark),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adsRemoved = context.watch<PurchaseProvider>().adsRemoved;
    return Scaffold(
      body: KraftPaper(
        child: SafeArea(
          child: Column(
            children: [
              WoodenHeader('rating_invite_label'.tr()),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!adsRemoved) ...[
                            const _WithoutAds(),
                            const SizedBox(height: 18),
                          ],
                          _buildDoors(context, adsRemoved: adsRemoved),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDoors(BuildContext context, {required bool adsRemoved}) =>
      PaperSheet(
        seed: 9,
        padding: const EdgeInsets.fromLTRB(8, 20, 8, 12),
        // So that the rows can show that they are touched.
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              if (adsRemoved)
                _Door(Icons.check_circle_rounded, Tones.leafDark,
                    'ads_removed_thanks', () => _open(context, const RemoveAdsPage())),
              _Door(Icons.shield_rounded, const Color(0xFF1F5F96),
                  'parent_dashboard', () => _openParents(context)),
              _Door(Icons.tune_rounded, Tones.bark, 'settings',
                  () => _open(context, const SettingsPage())),
              _Door(Icons.graphic_eq_rounded, Tones.pawDark, 'sound_credits',
                  () => _open(context, const CreditsPage())),
              _Door(Icons.info_rounded, Tones.plankDark, 'about_app',
                  () => _showAbout(context)),
            ],
          ),
        ),
      );
}

/// One row: a sign, a word and the arrow into the page.
class _Door extends StatelessWidget {
  const _Door(this.icon, this.color, this.word, this.onTap);

  final IconData icon;
  final Color color;

  /// The key of the word.
  final String word;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        minTileHeight: 60,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(icon, size: 28, color: color),
        title: Text(word.tr(), style: inkText(17)),
        trailing: const Icon(Icons.chevron_right_rounded, color: KraftPaper.ink),
        onTap: onTap,
      );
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
            Text(
              'promo_body'.tr(),
              style: inkText(15, color: KraftPaper.ink)
                  .copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.icon(
                onPressed: () => openRemoveAds(context, source: 'profile_card'),
                style: FilledButton.styleFrom(
                  backgroundColor: Tones.leafDark,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.block_rounded, size: 20),
                label: Text('remove_ads'.tr(),
                    style: inkText(16, color: Colors.white)),
              ),
            ),
          ],
        ),
      );
}
