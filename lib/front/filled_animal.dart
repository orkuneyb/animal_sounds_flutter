import 'dart:math';

import 'package:flutter/widgets.dart';

import '../models/animal.dart';
import '../stage/stage_facts.dart';
import '../widgets/animal_picture.dart';

/// An animal as large as its room allows. The pictures are square and leave
/// some space around the animal, more around a tall or a long one; that space
/// may lie outside the room.
class FilledAnimal extends StatelessWidget {
  const FilledAnimal(this.animal, {super.key, this.filter});

  final Animal animal;

  /// Takes the colours out of one that is not painted yet.
  final ColorFilter? filter;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, room) {
          final box = boxOf(animal);
          final side = min(room.maxWidth / box.width,
                  room.maxHeight / box.height) *
              .97;
          final picture = AnimalPicture(animal.imagePath, shownWidth: side);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: room.maxWidth / 2 - side * box.middle,
                top: (room.maxHeight - side * (box.top + box.bottom)) / 2,
                width: side,
                height: side,
                child: filter == null
                    ? picture
                    : ColorFiltered(colorFilter: filter!, child: picture),
              ),
            ],
          );
        },
      );
}
