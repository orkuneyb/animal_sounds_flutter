import 'package:flutter/material.dart';

/// Tells once when a person can have seen [child]: at least half of it stands
/// inside the list it belongs to, and no other page covers it.
class SeenCard extends StatefulWidget {
  const SeenCard({super.key, required this.onSeen, required this.child});

  /// Called after the frame that shows the card, never while it is built.
  final VoidCallback onSeen;
  final Widget child;

  @override
  State<SeenCard> createState() => _SeenCardState();
}

class _SeenCardState extends State<SeenCard> {
  ScrollPosition? _list;
  ModalRoute<Object?>? _page;
  bool _seen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page = ModalRoute.of(context);
    final list = Scrollable.of(context).position;
    if (list != _list) {
      _list?.removeListener(_look);
      _list = list..addListener(_look);
    }
    _look();
  }

  @override
  void dispose() {
    _list?.removeListener(_look);
    super.dispose();
  }

  /// The place of the card is known only once the frame is laid out.
  void _look() {
    if (!_seen) WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (_seen || !mounted || !(_page?.isCurrent ?? true)) return;
    final card = context.findRenderObject()! as RenderBox;
    final list =
        Scrollable.of(context).context.findRenderObject()! as RenderBox;
    final place = card.localToGlobal(Offset.zero, ancestor: list) & card.size;
    final inside = place.intersect(Offset.zero & list.size);
    if (inside.height < card.size.height / 2) return;
    _seen = true;
    widget.onSeen();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
