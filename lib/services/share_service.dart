import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

/// Shares the app with friends. Parent-area only; never throws.
class ShareService {
  /// Opens the system share sheet with a localized invitation.
  Future<void> share() async {
    AnalyticsService().shareTapped();
    final url = ExternalLinks.storePageUrl(ExternalLinks.appPackage);
    try {
      await SharePlus.instance.share(
        ShareParams(text: 'share_text'.tr(namedArgs: {'url': url})),
      );
    } catch (error) {
      debugPrint('Share failed: $error');
    }
  }
}
