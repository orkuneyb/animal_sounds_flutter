import 'package:flutter/widgets.dart';

import '../stage/stage_model.dart';

/// The picture hops at once and grows with the voice. With reduced motion it
/// stays as it is.
class CallingPicture extends StatelessWidget {
  const CallingPicture({super.key, required this.model, required this.child});

  final StageModel model;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: model,
        child: child,
        builder: (context, child) => model.calm
            ? child!
            : Transform.translate(
                offset: Offset(0, -16 * model.lift),
                child: Transform.scale(
                  scale: 1 + .06 * model.lift + .16 * model.level,
                  alignment: const Alignment(0, .8),
                  child: child,
                ),
              ),
      );
}
