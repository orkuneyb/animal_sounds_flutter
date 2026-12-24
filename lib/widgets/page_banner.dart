import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/purchase_provider.dart';
import 'banner_ad_widget.dart';

/// The banner below the content of a page, [gap] away from it, so that a
/// finger that means the last button does not open an ad.
///
/// The page has to keep it out of the navigation bar of the system, see
/// [SafeArea]. Takes no room once ads are removed.
class PageBanner extends StatelessWidget {
  const PageBanner({super.key});

  static const double gap = 16;

  @override
  Widget build(BuildContext context) {
    if (context.watch<PurchaseProvider>().adsRemoved) {
      return const SizedBox.shrink();
    }
    return const Padding(
      padding: EdgeInsets.only(top: gap),
      child: BannerAdWidget(),
    );
  }
}
