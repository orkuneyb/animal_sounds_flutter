import 'dart:async';
import 'dart:collection';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../models/achievement.dart';
import '../nature/tones.dart';
import 'medal.dart';

/// A new badge shows itself as a small medal in the corner and goes by itself.
/// It covers nothing a child is looking at and takes no touch: the window it
/// replaces lay over the animal just when it called. The badge itself is found
/// in the album.
class BadgeSigns {
  BadgeSigns._();

  static final Queue<Achievement> _waiting = Queue();

  /// Where one is shown right now.
  static OverlayState? _shownOn;

  /// Shows [badge] above whatever is open; several come one after the other.
  static void show(OverlayState overlay, Achievement badge) {
    _waiting.add(badge);
    if (!(_shownOn?.mounted ?? false)) _next(overlay);
  }

  static void _next(OverlayState overlay) {
    if (_waiting.isEmpty || !overlay.mounted) {
      _waiting.clear();
      _shownOn = null;
      return;
    }
    _shownOn = overlay;
    final badge = _waiting.removeFirst();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => BadgeSign(
        badge: badge,
        onGone: () {
          entry
            ..remove()
            ..dispose();
          _next(overlay);
        },
      ),
    );
    overlay.insert(entry);
  }
}

class BadgeSign extends StatefulWidget {
  const BadgeSign({super.key, required this.badge, required this.onGone});

  final Achievement badge;
  final VoidCallback onGone;

  static const Duration time = Duration(milliseconds: 2800);
  static const double size = 64;

  @override
  State<BadgeSign> createState() => _BadgeSignState();
}

class _BadgeSignState extends State<BadgeSign>
    with SingleTickerProviderStateMixin {
  late final AnimationController _way = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 380));
  late final Timer _timer;
  bool _told = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(BadgeSign.time, _leave);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_told) return;
    _told = true;
    MediaQuery.disableAnimationsOf(context) ? _way.value = 1 : _way.forward();
    SemanticsService.sendAnnouncement(
      View.of(context),
      '${'achievement_unlocked'.tr()} ${widget.badge.title.tr()}',
      Directionality.of(context),
    );
  }

  Future<void> _leave() async {
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _way.reverse().orCancel.catchError((Object _) {});
    }
    if (mounted) widget.onGone();
  }

  @override
  void dispose() {
    _timer.cancel();
    _way.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PositionedDirectional(
        // Below the buttons in the corner of every page.
        top: MediaQuery.viewPaddingOf(context).top + 84,
        end: 10,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: ScaleTransition(
              scale: CurvedAnimation(parent: _way, curve: Curves.easeOutBack),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: Tones.shadow, offset: Offset(0, 4)),
                  ],
                ),
                child: Medal(widget.badge, size: BadgeSign.size, won: true),
              ),
            ),
          ),
        ),
      );
}
