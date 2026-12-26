import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/wooden_header.dart';
import 'package:animal_sounds_flutter/pages/daily_discovery_page.dart';
import 'package:animal_sounds_flutter/pages/weekly_challenge_page.dart';
import 'package:animal_sounds_flutter/providers/promo_provider.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/providers/rating_invite_provider.dart';
import 'package:animal_sounds_flutter/today/day_photo.dart';
import 'package:animal_sounds_flutter/today/week_sheet.dart';
import 'package:animal_sounds_flutter/widgets/after_rest.dart';
import 'package:animal_sounds_flutter/widgets/page_appears.dart';
import 'package:animal_sounds_flutter/widgets/page_banner.dart';
import 'package:animal_sounds_flutter/widgets/promo_card.dart';
import 'package:animal_sounds_flutter/widgets/rating_invite_card.dart';
import 'package:animal_sounds_flutter/widgets/seen_card.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Today in the explorer's notebook: the animal of the day, now and then a
/// card for the parents, and the challenges of the week.
///
/// The card of another app of ours counts as advertising and Google Play
/// allows one place for it on a page, so a visit with a card has no banner.
/// That is settled before the page can be seen and stays: closing the card
/// must not bring a banner under the finger.
class TodayPage extends StatefulWidget {
  const TodayPage({super.key});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> with PageAppears {
  static const _place = RatingInvitePlace.today;

  final ScrollController _scroll = ScrollController();

  /// A card stood on the page when it came up.
  bool _withCard = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void onPageAppears() {
    // Whoever comes back to a scrolled page finds it as it was left.
    if (_scroll.hasClients && _scroll.offset > 0) return;
    final invite = context.read<RatingInviteProvider>()..pageAppears(_place);
    final promo = context.read<PromoProvider>()
      ..pageAppears(
        withAds: context.read<PurchaseProvider>().entitlement ==
            AdsEntitlement.notRemoved,
      );
    _withCard = invite.isOpenAt(_place) || promo.open != null;
  }

  void _open(Widget page) => Navigator.push(
      context, MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final card = _buildCard();
    return Scaffold(
      body: KraftPaper(
        child: SafeArea(
          child: Column(
            children: [
              WoodenHeader('today'.tr()),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, room) => SingleChildScrollView(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    // Closing the card moves the rest under the finger.
                    child: AfterRest.whenMoved(
                      card.isNotEmpty,
                      child: room.maxWidth >= 560 &&
                              room.maxWidth > room.maxHeight
                          ? _buildTwoPages(card, room.maxWidth)
                          : _buildOnePage(card),
                    ),
                  ),
                ),
              ),
              if (!_withCard) const PageBanner(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDay() =>
      DayPhoto(onTap: () => _open(const DailyDiscoveryPage()));

  Widget _buildWeek() =>
      WeekSheet(onTap: () => _open(const WeeklyChallengePage()));

  Widget _buildOnePage(List<Widget> card) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildDay(),
              ...card,
              const SizedBox(height: 22),
              _buildWeek(),
            ],
          ),
        ),
      );

  /// The notebook lies open on a screen that is wider than high.
  Widget _buildTwoPages(List<Widget> card, double width) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildDay()),
              SizedBox(width: width * .04),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [_buildWeek(), ...card],
                ),
              ),
            ],
          ),
        ),
      );

  /// The card of this visit with the space above it, or nothing.
  List<Widget> _buildCard() {
    final invited = context
        .select((RatingInviteProvider invite) => invite.isOpenAt(_place));
    final open = context.select((PromoProvider promo) => promo.open);
    final adsRemoved =
        context.select((PurchaseProvider purchase) => purchase.adsRemoved);
    final (card, onSeen) = switch (open) {
      _ when invited => (
          const RatingInviteCard(),
          context.read<RatingInviteProvider>().seen,
        ),
      final app? when !adsRemoved => (
          PromoCard(app: app),
          context.read<PromoProvider>().seen,
        ),
      _ => (null, null),
    };
    if (card == null) return const [];
    return [
      const SizedBox(height: 22),
      SeenCard(
        key: ValueKey(invited),
        onSeen: onSeen!,
        child: card,
      ),
    ];
  }
}
