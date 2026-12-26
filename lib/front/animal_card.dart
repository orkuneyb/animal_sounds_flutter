import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../nature/paper.dart';
import '../nature/tones.dart';
import '../nature/touch.dart';
import '../services/sound_player.dart';
import '../stage/scene.dart';
import '../stage/stage_model.dart';
import '../widgets/fitted_name.dart';
import '../widgets/pressable.dart';
import 'calling_picture.dart';
import 'filled_animal.dart';

/// One animal on the page of all animals. A tap makes it call, hop and grow
/// with its voice; it never opens a page. While it is the [open] one, a large
/// button of its own in the corner leads to its stage.
class AnimalCard extends StatefulWidget {
  const AnimalCard({
    super.key,
    required this.animal,
    required this.open,
    required this.model,
    required this.onTap,
    required this.onStage,
  });

  final Animal animal;

  /// Whether it is the animal that was called last.
  final bool open;

  /// Moves the animal that calls.
  final StageModel model;
  final VoidCallback onTap, onStage;

  @override
  State<AnimalCard> createState() => _AnimalCardState();
}

class _AnimalCardState extends State<AnimalCard> {
  @override
  void initState() {
    super.initState();
    if (widget.animal.hasSound) SoundPlayer.prepare(widget.animal.soundPath);
  }

  @override
  Widget build(BuildContext context) {
    final animal = widget.animal;
    final picture = FilledAnimal(animal);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Stirs(
            child: Pressable(
              semanticLabel: animal.name.tr(),
              onTap: widget.onTap,
              child: TouchFrame(
                ground: Scene.of(animal).look.ground,
                rimColor: widget.open ? Tones.paw : Colors.white,
                child: Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(5, 6, 5, 3),
                        child: widget.open
                            ? CallingPicture(model: widget.model, child: picture)
                            : picture,
                      ),
                    ),
                    _Name(animal.name.tr()),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (widget.open)
          // Low, where it hides no face.
          PositionedDirectional(
            bottom: 0,
            end: 0,
            child: _StageDoor(onTap: widget.onStage),
          ),
      ],
    );
  }
}

/// Grown-ups read it; it lies on the lower rim of the card.
class _Name extends StatelessWidget {
  const _Name(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Container(
        height: 30,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(15)),
        ),
        child: Center(child: FittedName(name, style: inkText(18))),
      );
}

/// Pops up in the corner of the card and leads to the stage.
class _StageDoor extends StatelessWidget {
  const _StageDoor({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 420),
        curve: Curves.elasticOut,
        builder: (context, grown, child) =>
            Transform.scale(scale: grown, child: child),
        child: Pressable(
          semanticLabel: 'open_stage'.tr(),
          onTap: onTap,
          child: const SizedBox.square(
            dimension: Touch.least,
            child: TouchFrame.round(
              ground: Tones.paw,
              rim: 4,
              child: Icon(Icons.zoom_out_map_rounded,
                  size: 34, color: Colors.white),
            ),
          ),
        ),
      );
}
