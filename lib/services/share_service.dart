import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

/// Shares the app with friends. Parent-area only; never throws.
class ShareService {
  /// Opens the system share sheet with a localized invitation. On an iPad it is
  /// a window that points to [from], and without that it does not open.
  Future<void> share({Rect? from}) async {
    AnalyticsService().shareTapped();
    final url = ExternalLinks.storePageUrl(ExternalLinks.appPackage);
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: 'share_text'.tr(namedArgs: {'url': url}),
          sharePositionOrigin: from,
        ),
      );
    } catch (error) {
      debugPrint('Share failed: $error');
    }
  }
}
