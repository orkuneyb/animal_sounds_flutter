import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'tones.dart';

/// How a thing looks that a child may tap: a thick white rim and a shadow.
/// Nothing else in the app has a white rim, so that a child of two can tell
/// what answers to a finger and what is only there to look at.
abstract final class Touch {
  /// The least side of such a thing, and the least room between two of them.
  static const double least = 64;
  static const double gap = 12;

  static const double rim = 5;

  /// Hard at its edge: a soft one costs a weak phone frames, and there are
  /// many of them on a page.
  static const List<BoxShadow> shadow = [
    BoxShadow(color: Color(0x4D201005), offset: Offset(0, 4)),
  ];
}

/// A coloured ground with [child] on it in the white rim of [Touch].
class TouchFrame extends StatelessWidget {
  const TouchFrame({
    super.key,
    required this.ground,
    required this.child,
    this.radius = 20,
    this.rim = Touch.rim,
    this.rimColor = Colors.white,
  });

  /// A round one.
  const TouchFrame.round({
    super.key,
    required this.ground,
    required this.child,
    this.rim = Touch.rim,
    this.rimColor = Colors.white,
  }) : radius = double.infinity;

  final Color ground;
  final Widget child;
  final double radius, rim;

  /// Another colour tells which of several is the one that is open.
  final Color rimColor;

  @override
  Widget build(BuildContext context) {
    final round = radius.isInfinite;
    BoxDecoration shape(Color color, double radius,
            {List<BoxShadow>? shadow}) =>
        BoxDecoration(
          color: color,
          shape: round ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: round ? null : BorderRadius.circular(radius),
          boxShadow: shadow,
        );
    return DecoratedBox(
      decoration: shape(rimColor, radius, shadow: Touch.shadow),
      child: Padding(
        padding: EdgeInsets.all(rim),
        child: DecoratedBox(
          decoration: shape(ground, max(0, radius - rim)),
          child: child,
        ),
      ),
    );
  }
}

/// Lets one of the things to tap below it stir now and then, never more than
/// one at a time: enough to say "touch me" and nothing a weak phone feels.
/// Still while [resting], and always with reduced motion.
class Stirring extends StatefulWidget {
  const Stirring({super.key, required this.child, this.resting});

  final Widget child;

  /// True while something else has the attention of the child.
  final ValueGetter<bool>? resting;

  static const Duration every = Duration(milliseconds: 2600);

  @override
  State<Stirring> createState() => _StirringState();
}

class _StirringState extends State<Stirring> {
  final Random _random = Random();
  final Set<_StirsState> _things = {};
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    _timer = MediaQuery.disableAnimationsOf(context) ||
            !TickerMode.valuesOf(context).enabled
        ? null
        : Timer.periodic(Stirring.every, (_) => _stirOne());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _stirOne() {
    if (widget.resting?.call() ?? false) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final seen = [for (final thing in _things) if (thing.inView) thing];
    if (seen.isEmpty) return;
    seen[_random.nextInt(seen.length)].stir();
  }

  @override
  Widget build(BuildContext context) =>
      _StirringScope(state: this, child: widget.child);
}

class _StirringScope extends InheritedWidget {
  const _StirringScope({required this.state, required super.child});

  final _StirringState state;

  @override
  bool updateShouldNotify(_StirringScope old) => old.state != state;
}

/// Something below a [Stirring] that may stir.
class Stirs extends StatefulWidget {
  const Stirs({super.key, required this.child});

  final Widget child;

  @override
  State<Stirs> createState() => _StirsState();
}

class _StirsState extends State<Stirs> with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700));
  _StirringState? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope =
        context.dependOnInheritedWidgetOfExactType<_StirringScope>()?.state;
    if (scope == _scope) return;
    _scope?._things.remove(this);
    _scope = scope?.._things.add(this);
  }

  @override
  void dispose() {
    _scope?._things.remove(this);
    _turn.dispose();
    super.dispose();
  }

  bool get inView {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return false;
    final middle = box.localToGlobal(box.size.center(Offset.zero));
    return (Offset.zero & MediaQuery.sizeOf(context)).contains(middle);
  }

  void stir() => _turn.forward(from: 0);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _turn,
        child: widget.child,
        builder: (context, child) {
          if (!_turn.isAnimating) return child!;
          // Three swings that die away.
          final swing = sin(_turn.value * 6 * pi) * (1 - _turn.value);
          return Transform.rotate(angle: swing * .05, child: child);
        },
      );
}

/// A small round button for parents, in a corner and without a white rim.
class ParentButton extends StatelessWidget {
  const ParentButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onTap,
        tooltip: label,
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        icon: Icon(icon, size: 26, color: Tones.bark),
      );
}
