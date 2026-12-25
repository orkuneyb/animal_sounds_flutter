import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/purchase_provider.dart';
import 'banner_ad_widget.dart';

/// The banner below the content of a page, [gap] away from it, so that a
/// finger that means the last button does not open an ad.
///
/// Its place is kept free from the start: a banner that pushed the content
/// away would appear right under the finger. Takes no room once ads are
/// removed, nor in a window below [leastWindow]. The page has to keep it out
/// of the navigation bar of the system, see [SafeArea].
class PageBanner extends StatelessWidget {
  const PageBanner({super.key});

  /// The least distance between a banner and anything to tap.
  static const double gap = 16;

  /// Next to another app a window can be so low that a banner would leave
  /// hardly anything of the page.
  static const double leastWindow = 300;

  @override
  Widget build(BuildContext context) {
    if (context.watch<PurchaseProvider>().adsRemoved ||
        MediaQuery.sizeOf(context).height < leastWindow) {
      return const SizedBox.shrink();
    }
    return const Padding(
      padding: EdgeInsets.only(top: gap),
      child: BannerAdWidget(reserveSpace: true),
    );
  }
}
