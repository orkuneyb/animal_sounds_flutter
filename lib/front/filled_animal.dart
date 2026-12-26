import 'dart:math';

import 'package:flutter/widgets.dart';

import '../models/animal.dart';
import '../paint/pale_picture.dart';
import '../stage/stage_facts.dart';
import '../widgets/animal_picture.dart';

/// An animal as large as its room allows. The pictures are square and leave
/// some space around the animal, more around a tall or a long one; that space
/// may lie outside the room.
class FilledAnimal extends StatelessWidget {
  const FilledAnimal(this.animal, {super.key, this.pale = false});

  final Animal animal;

  /// Without its colours, as one that is not painted yet.
  final bool pale;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, room) {
          final box = boxOf(animal);
          final side = min(room.maxWidth / box.width,
                  room.maxHeight / box.height) *
              .97;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: room.maxWidth / 2 - side * box.middle,
                top: (room.maxHeight - side * (box.top + box.bottom)) / 2,
                width: side,
                height: side,
                child: pale
                    ? PalePicture(animal.imagePath, shownWidth: side)
                    : AnimalPicture(animal.imagePath, shownWidth: side),
              ),
            ],
          );
        },
      );
}
