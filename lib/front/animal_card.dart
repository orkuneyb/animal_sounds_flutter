import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../nature/paper.dart';
import '../nature/tones.dart';
import '../nature/touch.dart';
import '../services/sound_player.dart';
import '../stage/animal_photo.dart';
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
  final VoidCallback onTap;

  /// Opens the stage. False if the tap was taken for one more on the card.
  final bool Function() onStage;

  @override
  State<AnimalCard> createState() => _AnimalCardState();
}

class _AnimalCardState extends State<AnimalCard> {
  /// Where the last finger came down, from the left edge.
  double? _finger;

  /// The button to the stage stands on the other half of the card than the
  /// finger that called the animal. A small child taps the same place again
  /// and again, and that must never open a page.
  bool _doorLeft = false;

  void _keepDoorAway() {
    final finger = _finger, width = context.size?.width;
    if (finger == null || width == null) return;
    final left = finger > width / 2;
    if (left != _doorLeft) setState(() => _doorLeft = left);
  }

  @override
  void initState() {
    super.initState();
    if (widget.animal.hasSound) SoundPlayer.prepare(widget.animal.soundPath);
  }

  @override
  Widget build(BuildContext context) {
    final animal = widget.animal;
    final picture = FilledAnimal(animal);
    return Listener(
      onPointerDown: (event) => _finger = event.localPosition.dx,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Stirs(
              child: Pressable(
                semanticLabel: animal.name.tr(),
                onTap: () {
                  _keepDoorAway();
                  widget.onTap();
                },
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
            // Over the edge of the card, so that it hides little of the animal
            // and nothing of its name.
            Positioned(
              top: -_StageDoor.over,
              left: _doorLeft ? -_StageDoor.over : null,
              right: _doorLeft ? null : -_StageDoor.over,
              child: _StageDoor(
                key: ValueKey(_doorLeft),
                animal: animal,
                onTap: () {
                  if (!widget.onStage()) _keepDoorAway();
                },
              ),
            ),
        ],
      ),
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

/// Pops up in the corner of the card and leads to the stage. It shows what is
/// there: the animal itself, large in the landscape it lives in.
class _StageDoor extends StatelessWidget {
  const _StageDoor({super.key, required this.animal, required this.onTap});

  final Animal animal;
  final VoidCallback onTap;

  /// Hardly over the edge of the card: the next one is only [Touch.gap] and a
  /// little more away.
  static const double over = 2;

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
          child: SizedBox.square(
            dimension: Touch.least + 6,
            child: TouchFrame.round(
              ground: Scene.of(animal).look.haze,
              rimColor: Tones.paw,
              child: ClipOval(child: AnimalPhoto(animal, large: true)),
            ),
          ),
        ),
      );
}
