import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/purchase_provider.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/page_banner.dart';

/// Hands the one banner of the first page to the place that is open. It moves
/// with the child from place to place, so that going to and fro asks for no
/// new ad each time.
class FrontBanner extends InheritedWidget {
  const FrontBanner({super.key, required this.banner, required super.child});

  final Widget banner;

  /// The banner to show, or one of its own for a page that stands alone.
  static Widget of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FrontBanner>()?.banner ??
      const BannerAdWidget(reserveSpace: true);

  @override
  bool updateShouldNotify(FrontBanner old) => old.banner != banner;
}

/// The banner at the very top of a page a child taps fast: far from the cards
/// and from the large buttons at the bottom. Takes no room once ads are
/// removed, nor in a very low window.
class TopBanner extends StatelessWidget {
  const TopBanner({super.key, this.gap = PageBanner.gap});

  /// The room between it and the next thing to tap.
  final double gap;

  @override
  Widget build(BuildContext context) {
    if (context.watch<PurchaseProvider>().adsRemoved ||
        MediaQuery.sizeOf(context).height < 420) {
      return const SizedBox(height: 8);
    }
    return Padding(
      padding: EdgeInsets.only(top: 4, bottom: gap),
      child: FrontBanner.of(context),
    );
  }
}
