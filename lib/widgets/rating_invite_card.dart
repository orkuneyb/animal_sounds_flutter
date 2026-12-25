import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/providers/rating_invite_provider.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:animal_sounds_flutter/widgets/link_failed_message.dart';
import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Invites parents to rate the app on Google Play.
///
/// Stands inside the page and never covers it. It shows no stars, because a
/// row of stars looks as if the rating were given right here, and no animals,
/// because it is not meant for the child.
class RatingInviteCard extends StatefulWidget {
  const RatingInviteCard({super.key, this.behindGate = false});

  /// Whether the parent gate was passed on the way to the page of this card.
  /// "Rate" then does not ask it a second time.
  final bool behindGate;

  @override
  State<RatingInviteCard> createState() => _RatingInviteCardState();
}

class _RatingInviteCardState extends State<RatingInviteCard> {
  /// True from the tap on "Rate" until the store page is open or the parent
  /// gate, if it is asked, was left.
  bool _busy = false;

  Future<void> _rate() async {
    if (_busy) return;
    _busy = true;
    final invite = context.read<RatingInviteProvider>();
    if (!widget.behindGate && !await ParentGateWidget.showAsDialog(context)) {
      _busy = false;
      return;
    }
    final opened = await ExternalLinks.openStorePage(
      ExternalLinks.appPackage,
      campaign: 'rating_invite',
    );
    if (opened) {
      AnalyticsService().ratingInviteAction('rate');
      invite.closeForGood();
      return;
    }
    if (mounted) {
      showLinkFailedMessage(
          context, ExternalLinks.storePageUrl(ExternalLinks.appPackage));
    }
    AnalyticsService().ratingInviteAction('later');
    invite.postpone();
  }

  void _later() {
    if (_busy) return;
    AnalyticsService().ratingInviteAction('later');
    context.read<RatingInviteProvider>().postpone();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: PaperTile(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildLabel(),
            const SizedBox(height: 8),
            Text('rating_invite_title'.tr(), style: inkText(18)),
            const SizedBox(height: 4),
            Text('rating_invite_body'.tr(), style: readText(15)),
            const SizedBox(height: 8),
            _buildButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel() {
    return Row(
      children: [
        const Icon(Icons.shield_rounded, size: 18, color: Color(0xFF1F5F96)),
        const SizedBox(width: 6),
        Expanded(
          child: Text('rating_invite_label'.tr(), style: readText(14)),
        ),
      ],
    );
  }

  Widget _buildButtons() {
    const size = Size(64, 48);
    return OverflowBar(
      alignment: MainAxisAlignment.end,
      overflowAlignment: OverflowBarAlignment.end,
      overflowDirection: VerticalDirection.up,
      spacing: 8,
      children: [
        TextButton(
          onPressed: _later,
          style: TextButton.styleFrom(minimumSize: size),
          child: Text('rating_invite_later'.tr()),
        ),
        FilledButton(
          onPressed: _rate,
          // Soft: children see this card, too.
          style: FilledButton.styleFrom(
            minimumSize: size,
            backgroundColor: Tones.heartwood,
            foregroundColor: Tones.bark,
          ),
          child: Text('rating_invite_rate'.tr()),
        ),
      ],
    );
  }
}
