import 'package:animal_sounds_flutter/services/notification_service.dart';
import 'package:flutter/widgets.dart';

/// Keeps the whole app in one language when a parent chooses another.
///
/// Flutter builds only those widgets anew that ask for the language. Most ask
/// for a text with `tr()`, which nobody notices, so the pages that are open
/// below the settings would go on in the old one.
class InOneLanguage extends StatefulWidget {
  const InOneLanguage({super.key, required this.child});

  final Widget child;

  @override
  State<InOneLanguage> createState() => _InOneLanguageState();
}

class _InOneLanguageState extends State<InOneLanguage> {
  Locale? _locale;

  /// Called once the texts of a new language are there.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    final before = _locale;
    _locale = locale;
    if (before == null || before == locale) return;
    (context as Element).visitChildren(_buildAnew);
    // They were written when they were planned.
    NotificationService().rescheduleEnabledReminders();
  }

  static void _buildAnew(Element element) {
    element.markNeedsBuild();
    element.visitChildren(_buildAnew);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
