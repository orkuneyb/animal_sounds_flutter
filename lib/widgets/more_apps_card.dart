import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:animal_sounds_flutter/utils/colors/colors.dart';
import 'package:animal_sounds_flutter/utils/styles.dart';
import 'package:animal_sounds_flutter/widgets/animal_picture.dart';
import 'package:animal_sounds_flutter/widgets/link_failed_message.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// Our other game, Animal Match, with a link to its store page.
///
/// For the parent dashboard only, so that it stays behind the parent gate.
/// Google Play counts it as advertising in a children's app: keep it the only
/// one on its page, and let it say whose game it is and where the tap leads.
class MoreAppsCard extends StatelessWidget {
  const MoreAppsCard({super.key});

  static const _package = 'com.devork.animalmatch';

  Future<void> _open(BuildContext context) async {
    AnalyticsService().moreAppsTapped('animal_match');
    final opened = await ExternalLinks.openStorePage(
      _package,
      campaign: 'parent_dashboard',
    );
    if (opened || !context.mounted) return;
    showLinkFailedMessage(context, ExternalLinks.storePageUrl(_package));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _open(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const _MatchingPair(),
                const SizedBox(width: 16),
                Expanded(child: _buildTexts()),
                const SizedBox(width: 8),
                const Icon(Icons.open_in_new_rounded,
                    size: 20, color: AppColors.outline),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTexts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'animal_match_name'.tr(),
          style: AppTextStyles.bodyLarge.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'animal_match_desc'.tr(),
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'more_apps_note'.tr(),
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Two cards with the same animal, as in the memory game.
class _MatchingPair extends StatelessWidget {
  const _MatchingPair();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 64,
      child: Stack(
        children: [
          Positioned(left: 0, top: 0, child: _card(-0.12)),
          Positioned(right: 0, bottom: 0, child: _card(0.12)),
        ],
      ),
    );
  }

  Widget _card(double angle) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: 44,
        height: 52,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.primaryContainer,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: const AnimalPicture(
          'assets/animal_images/red_panda.png',
          shownWidth: 32,
        ),
      ),
    );
  }
}
