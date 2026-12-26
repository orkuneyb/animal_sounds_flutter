import 'dart:async';

import 'package:flutter/widgets.dart';

/// Takes no touch until it has been there for a moment and no finger drums on
/// it any more.
///
/// For whatever comes up by itself and opens an ad or leaves the page: a small
/// child taps the same place again and again, and the last of those taps meant
/// what was there before.
class AfterRest extends StatefulWidget {
  const AfterRest({super.key, required this.child}) : moved = null;

  /// For what is there from the start and may be tapped at once, but moves
  /// when [moved] changes.
  const AfterRest.whenMoved(Object this.moved,
      {super.key, required this.child});

  final Object? moved;
  final Widget child;

  /// How long nobody may have touched it.
  static const Duration rest = Duration(milliseconds: 800);

  @override
  State<AfterRest> createState() => _AfterRestState();
}

class _AfterRestState extends State<AfterRest> {
  Timer? _timer;
  late bool _ready = widget.moved != null;

  @override
  void initState() {
    super.initState();
    if (!_ready) _wait();
  }

  @override
  void didUpdateWidget(AfterRest old) {
    super.didUpdateWidget(old);
    if (old.moved == widget.moved) return;
    _ready = false;
    _wait();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _wait() {
    _timer?.cancel();
    _timer = Timer(AfterRest.rest, () => setState(() => _ready = true));
  }

  void _touched(PointerDownEvent event) {
    if (!_ready) _wait();
  }

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _touched,
        child: AbsorbPointer(absorbing: !_ready, child: widget.child),
      );
}
