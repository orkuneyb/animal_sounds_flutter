import 'package:flutter/material.dart';

import '../nature/tones.dart';

/// A hand that shows once what to do here: it comes down on an animal, again
/// and again, until the child does the same. It takes no touch itself.
class HandHint extends StatefulWidget {
  const HandHint({super.key, this.size = 84});

  final double size;

  @override
  State<HandHint> createState() => _HandHintState();
}

class _HandHintState extends State<HandHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tap = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _tap.value = .5;
    } else if (!_tap.isAnimating) {
      _tap.repeat();
    }
  }

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ExcludeSemantics(
          child: AnimatedBuilder(
            animation: _tap,
            builder: (context, _) {
              // Down in the first half, a rest on the animal, and up again.
              final down = Curves.easeInOut.transform(
                  (1 - (2 * _tap.value - 1).abs() * 1.6).clamp(0.0, 1.0));
              return SizedBox.square(
                dimension: widget.size * 1.5,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Opacity(
                      opacity: down,
                      child: Container(
                        width: widget.size * (.5 + .5 * down),
                        height: widget.size * (.5 + .5 * down),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 5),
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(widget.size * .16,
                          widget.size * (.30 + .30 * (1 - down))),
                      child: Stack(
                        children: [
                          Icon(Icons.touch_app_rounded,
                              size: widget.size * 1.12, color: Tones.bark),
                          Padding(
                            padding: EdgeInsets.all(widget.size * .06),
                            child: Icon(Icons.touch_app_rounded,
                                size: widget.size, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
}
