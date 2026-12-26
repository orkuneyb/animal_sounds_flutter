import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

import '../front/filled_animal.dart';
import '../models/animal.dart';
import '../nature/tones.dart';
import '../nature/touch.dart';
import '../stage/scene.dart';
import '../widgets/pressable.dart';

/// A round button of the painting page.
class PaintButton extends StatelessWidget {
  const PaintButton({
    super.key,
    required this.icon,
    required this.label,
    required this.ground,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color ground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        semanticLabel: label,
        onTap: onTap,
        child: SizedBox.square(
          dimension: Touch.least,
          child: TouchFrame.round(
            ground: ground,
            rim: 4,
            child: Icon(icon, size: 36, color: Tones.bark),
          ),
        ),
      );
}

/// Leads to the free painting with all its colours.
class RainbowPencil extends StatelessWidget {
  const RainbowPencil({super.key, required this.onTap});

  final VoidCallback onTap;

  static const _colors = [
    Color(0xFFE53935), Color(0xFFFB8C00), Color(0xFFFDD835), //
    Color(0xFF43A047), Color(0xFF1E88E5), Color(0xFF8E24AA),
  ];

  @override
  Widget build(BuildContext context) => Pressable(
        semanticLabel: 'paint_free'.tr(),
        onTap: onTap,
        child: SizedBox.square(
          dimension: Touch.least,
          child: TouchFrame.round(
            ground: Colors.white,
            rim: 4,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                    colors: [..._colors, Color(0xFFE53935)]),
              ),
              child: Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: Colors.white),
                  child: const Icon(Icons.edit_rounded,
                      size: 28, color: Tones.bark),
                ),
              ),
            ),
          ),
        ),
      );
}

/// The one thing to do once an animal is painted: large, and with the picture
/// of the one that waits.
class NextAnimalButton extends StatelessWidget {
  const NextAnimalButton({super.key, required this.animal, required this.onTap});

  final Animal animal;
  final VoidCallback onTap;

  static const double _side = 112;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 500),
        curve: Curves.elasticOut,
        builder: (context, grown, child) =>
            Transform.scale(scale: grown, child: child),
        child: Pressable(
          semanticLabel: '${'next_animal'.tr()}: ${animal.name.tr()}',
          onTap: onTap,
          child: SizedBox(
            width: _side * 1.35,
            height: _side,
            child: TouchFrame(
              ground: Scene.of(animal).look.ground,
              radius: 28,
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: FilledAnimal(animal, pale: true),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded,
                      size: 44, color: Colors.white),
                  const SizedBox(width: 6),
                ],
              ),
            ),
          ),
        ),
      );
}
