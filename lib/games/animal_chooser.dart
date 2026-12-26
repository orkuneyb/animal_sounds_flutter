import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../nature/paper.dart';
import '../nature/tones.dart';
import '../nature/touch.dart';
import '../repositories/animal_repository.dart';
import '../stage/scene.dart';
import '../utils/system_bars.dart';
import '../widgets/animal_picture.dart';
import '../widgets/fitted_name.dart';
import '../widgets/pressable.dart';

/// Slides in a sheet with all the animals; the one that is tapped comes back.
Future<Animal?> chooseAnimal(BuildContext context) =>
    showModalBottomSheet<Animal>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const SystemBars(child: _Chooser()),
    );

class _Chooser extends StatelessWidget {
  const _Chooser();

  static const int _columns = 4;

  /// A sheet is never wider.
  static const double _widest = 640;

  @override
  Widget build(BuildContext context) {
    final animals = AnimalRepository.animals;
    final side =
        min(MediaQuery.sizeOf(context).width, _widest) / _columns;
    return DraggableScrollableSheet(
      initialChildSize: .65,
      minChildSize: .4,
      maxChildSize: .85,
      expand: false,
      builder: (context, scroll) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Column(
          children: [
            // To pull the sheet up or down with.
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Tones.plankDark,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'compare_choose_animal'.tr(),
              textAlign: TextAlign.center,
              style: inkText(20),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: GridView.builder(
                controller: scroll,
                padding: EdgeInsets.only(
                    bottom: 16 + MediaQuery.paddingOf(context).bottom),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _columns,
                  mainAxisSpacing: Touch.gap,
                  crossAxisSpacing: Touch.gap,
                  childAspectRatio: .74,
                ),
                itemCount: animals.length,
                itemBuilder: (context, i) => _Choice(
                  animal: animals[i],
                  side: side,
                  onTap: () => Navigator.pop(context, animals[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.animal,
    required this.side,
    required this.onTap,
  });

  final Animal animal;
  final double side;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        semanticLabel: animal.name.tr(),
        onTap: onTap,
        child: Column(
          children: [
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: TouchFrame(
                  ground: Scene.of(animal).look.ground,
                  rim: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: AnimalPicture(animal.imagePath, shownWidth: side),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 30,
              child: FittedName(animal.name.tr(), style: inkText(15)),
            ),
          ],
        ),
      );
}
