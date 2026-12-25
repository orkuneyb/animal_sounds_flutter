import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../nature/note.dart';

/// Tells the parent that no app could open [url], and what the address is.
void showLinkFailedMessage(BuildContext context, String url) => showNote(
      context,
      'link_open_failed'.tr(namedArgs: {'url': url}),
      icon: Icons.link_off_rounded,
      duration: const Duration(seconds: 6),
    );
