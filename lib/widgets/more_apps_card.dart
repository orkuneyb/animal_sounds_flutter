import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_rows.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:animal_sounds_flutter/widgets/link_failed_message.dart';
import 'package:animal_sounds_flutter/widgets/matching_pair.dart';
import 'package:animal_sounds_flutter/widgets/whole_words.dart';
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

  /// Whether the store of this phone has the game.
  static bool get canOpen => ExternalLinks.hasStorePage(_package);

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
  Widget build(BuildContext context) => PaperRows(seed: 2, children: [
        InkWell(
          onTap: () => _open(context),
          borderRadius: BorderRadius.circular(PaperTile.radius),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const MatchingPair(),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('animal_match_name'.tr(), style: inkText(17)),
                      const SizedBox(height: 2),
                      WholeWords('animal_match_desc'.tr(), style: readText(15)),
                      const SizedBox(height: 4),
                      WholeWords('more_apps_note'.tr(), style: readText(14)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.open_in_new_rounded,
                    size: 22, color: KraftPaper.ink),
              ],
            ),
          ),
        ),
      ]);
}
