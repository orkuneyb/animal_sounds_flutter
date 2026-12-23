import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// Tells the parent that no app could open [url], and what the address is.
void showLinkFailedMessage(BuildContext context, String url) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('link_open_failed'.tr(namedArgs: {'url': url})),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
