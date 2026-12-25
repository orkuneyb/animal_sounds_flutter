import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../nature/paw.dart';
import '../nature/plank.dart';
import '../nature/tones.dart';
import '../widgets/animal_picture.dart';
import '../widgets/pressable.dart';
import 'scene.dart';
import 'stage_model.dart';

/// The landscape behind everything; its colours alone until it is loaded.
class Backdrop extends StatelessWidget {
  const Backdrop(this.scene, {super.key});

  final Scene scene;

  @override
  Widget build(BuildContext context) {
    final look = scene.look;
    // Never both: a full screen painted twice costs a weak phone too much.
    final colors = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [look.sky, look.haze, look.ground, look.shade],
          stops: const [0, .44, .46, 1],
        ),
      ),
      child: const SizedBox.expand(),
    );
    return Image.asset(
      scene.picture,
      key: ValueKey(scene),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      excludeFromSemantics: true,
      // It is shown larger than it is; a better filter would change nothing.
      filterQuality: FilterQuality.low,
      frameBuilder: (_, picture, frame, atOnce) =>
          frame == null && !atOnce ? colors : picture,
      errorBuilder: (_, _, _) => colors,
    );
  }
}

/// A line of text on a pale leaf, readable on any landscape. A long one
/// shrinks to [height].
class StageNote extends StatelessWidget {
  const StageNote(this.text, {super.key, required this.height});

  final String text;
  final double height;

  @override
  Widget build(BuildContext context) {
    final size = (height * .29).clamp(14.0, 26.0);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xF2FFFFFF),
        borderRadius: BorderRadiusDirectional.only(
          topStart: Radius.circular(size * .3),
          topEnd: Radius.circular(size * 1.5),
          bottomStart: Radius.circular(size * 1.5),
          bottomEnd: Radius.circular(size * .3),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
            horizontal: size * 1.1, vertical: size * .35),
        child: LayoutBuilder(
          builder: (context, room) => FittedBox(
            fit: BoxFit.scaleDown,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: room.maxWidth),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: carvedText(size, color: Tones.bark, relief: false)
                    .copyWith(fontWeight: FontWeight.w800, height: 1.22),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The one button that matters: it makes the animal call and beats with its
/// voice. Without [onTap] the sound is still missing.
class CallPaw extends StatelessWidget {
  const CallPaw({super.key, required this.model, required this.onTap});

  final StageModel model;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, room) {
          final size = room.biggest.shortestSide, tap = onTap;
          final paw = _buildPaw(size, sounds: tap != null);
          if (tap == null) {
            return Semantics(
              label: 'sound_coming_soon'.tr(),
              child: ExcludeSemantics(child: paw),
            );
          }
          return Semantics(
            button: true,
            label: 'play_sound'.tr(),
            onTap: tap,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapDown: (_) => tap(),
              child: AnimatedBuilder(
                animation: model,
                builder: (context, child) => Transform.scale(
                  scale: model.calm
                      ? 1
                      : 1 + model.level * .06 - model.land * .06,
                  child: child,
                ),
                child: RepaintBoundary(child: paw),
              ),
            ),
          );
        },
      );

  Widget _buildPaw(double size, {required bool sounds}) => CustomPaint(
        painter: sounds
            ? const PawPainter(Tones.paw, edge: Tones.pawDark)
            : const PawPainter(Color(0xFFB9AFA2), edge: Color(0xFF8E8477)),
        child: SizedBox(
          width: size,
          height: size * .94,
          child: Align(
            alignment: const Alignment(0, .58),
            child: Icon(
              sounds ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              color: Colors.white,
              size: size * .36,
            ),
          ),
        ),
      );
}

/// A signpost to the neighbour, who already looks out of it.
class NeighbourBoard extends StatelessWidget {
  const NeighbourBoard(
    this.animal, {
    super.key,
    required this.end,
    required this.label,
    required this.onTap,
  });

  final Animal animal;

  /// The end the board points to.
  final PlankEnd end;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        semanticLabel: '$label: ${animal.name.tr()}',
        child: LayoutBuilder(
          builder: (context, room) {
            final height = room.maxHeight;
            // Away from the tip there is more wood.
            final inset = EdgeInsetsDirectional.only(
              start: end == PlankEnd.start ? height * .30 : height * .08,
              end: end == PlankEnd.end ? height * .30 : height * .08,
              top: height * .03,
              bottom: height * .03,
            );
            return Plank(
              point: end,
              seed: end == PlankEnd.start ? 9 : 8,
              nails: false,
              padding: inset,
              child: Center(
                child: AnimalPicture(animal.imagePath, shownWidth: height),
              ),
            );
          },
        ),
      );
}
