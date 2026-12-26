import 'package:animal_sounds_flutter/models/promoted_app.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/providers/promo_provider.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:animal_sounds_flutter/widgets/link_failed_message.dart';
import 'package:animal_sounds_flutter/widgets/matching_pair.dart';
import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:animal_sounds_flutter/widgets/whole_words.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Shows parents another app of ours, now and then.
///
/// Google Play counts it as advertising in a children's app: it says so on top
/// and whose app it is, can be closed at once, and stands on no page that has
/// other advertising. The store page opens only behind the parent gate.
class PromoCard extends StatefulWidget {
  const PromoCard({super.key, required this.app});

  final PromotedApp app;

  @override
  State<PromoCard> createState() => _PromoCardState();
}

class _PromoCardState extends State<PromoCard> {
  /// True from the tap on the card until the parent gate or the store page
  /// has answered.
  bool _busy = false;

  Future<void> _openStore() async {
    if (_busy) return;
    _busy = true;
    final promo = context.read<PromoProvider>();
    final package = widget.app.package;
    if (await ParentGateWidget.showAsDialog(context)) {
      final opened =
          await ExternalLinks.openStorePage(package, campaign: 'explore_promo');
      if (opened) {
        promo.storeOpened();
      } else if (mounted) {
        showLinkFailedMessage(context, ExternalLinks.storePageUrl(package));
      }
    }
    _busy = false;
  }

  @override
  Widget build(BuildContext context) {
    return PaperTile(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(PaperTile.radius),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTopRow(),
            InkWell(
              onTap: _openStore,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Row(
                  children: [
                    _buildPicture(),
                    const SizedBox(width: 16),
                    Expanded(child: _buildTexts()),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Outside the area that opens the store, so that a finger next to the
  /// close button does nothing.
  Widget _buildTopRow() {
    return Row(
      children: [
        const SizedBox(width: 16),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                border: Border.all(color: Tones.plankDark, width: 1.5),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('app_promo_label'.tr(),
                  style: inkText(13, color: KraftPaper.ink)),
            ),
          ),
        ),
        IconButton(
          onPressed: () => context.read<PromoProvider>().close(),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(Icons.close_rounded),
          color: Tones.bark,
        ),
      ],
    );
  }

  Widget _buildPicture() => switch (widget.app) {
        PromotedApp.animalMatch => const MatchingPair(),
        PromotedApp.vehicleSounds => const Icon(Icons.directions_car_rounded,
            size: 64, color: Tones.leafDark),
      };

  Widget _buildTexts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('app_promo_title'.tr(), style: readText(15)),
        const SizedBox(height: 2),
        Text('${widget.app.id}_name'.tr(), style: inkText(17)),
        const SizedBox(height: 2),
        WholeWords('${widget.app.id}_desc'.tr(), style: readText(15)),
        const SizedBox(height: 4),
        WholeWords('more_apps_note'.tr(), style: readText(14)),
      ],
    );
  }
}
