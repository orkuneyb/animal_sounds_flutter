import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/utils/colors/colors.dart';
import 'package:animal_sounds_flutter/widgets/animal_picture.dart';
import 'package:flutter/material.dart';

/// Two cards with the same animal, as in the memory game.
class MatchingPair extends StatelessWidget {
  const MatchingPair({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 64,
      child: Stack(
        children: [
          Positioned(left: 0, top: 0, child: _card(-0.12)),
          Positioned(right: 0, bottom: 0, child: _card(0.12)),
        ],
      ),
    );
  }

  Widget _card(double angle) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: 44,
        height: 52,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.primaryContainer,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: AnimalPicture(
          Animal.pictureOf('red_panda'),
          shownWidth: 32,
        ),
      ),
    );
  }
}
