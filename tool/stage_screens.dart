import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/stage/animal_painter.dart';
import 'package:animal_sounds_flutter/stage/scene.dart';
import 'package:animal_sounds_flutter/stage/scene_painters.dart';
import 'package:animal_sounds_flutter/stage/stage_facts.dart';
import 'package:animal_sounds_flutter/stage/stage_layout.dart';
import 'package:animal_sounds_flutter/stage/stage_model.dart';
import 'package:animal_sounds_flutter/stage/stage_parts.dart';
import 'package:animal_sounds_flutter/stage/stage_picture.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens_kit.dart';

/// Every animal on its stage, to look for one that floats above the ground,
/// hides behind a button or is torn by its own voice.
///
///     flutter test tool/stage_screens.dart
///
/// Each picture shows twelve animals: above still, below in the middle of the
/// loudest second.
void main() {
  setUpAll(() => loadScreenFonts('tr-TR'));

  const across = 12;
  final animals = AnimalRepository.animals;
  for (var from = 0; from < animals.length; from += across) {
    final some = animals.skip(from).take(across).toList();
    testWidgets('from ${some.first.name}', (tester) async {
      final pictures = {for (final animal in some) animal: StagePicture()};
      await takeScreen(
        tester,
        'stage-${'${from ~/ across}'.padLeft(2, '0')}',
        Builder(
          builder: (context) {
            for (final MapEntry(key: animal, value: picture)
                in pictures.entries) {
              picture.load(
                  animal.imagePath, createLocalImageConfiguration(context));
            }
            return Column(
              children: [
                for (final calling in [false, true])
                  Expanded(
                    child: Row(
                      children: [
                        for (final animal in some)
                          Expanded(
                            child: _Stage(animal, pictures[animal]!, calling),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        language: 'tr-TR',
        width: 360.0 * across,
        height: 1280,
        pixelRatio: .5,
        then: () => tester.runAsync(() async {
          for (final animal in some) {
            await precacheImage(AssetImage(animal.imagePath),
                tester.element(find.byType(Column).first));
          }
        }),
      );
      for (final picture in pictures.values) {
        picture.dispose();
      }
    });
  }
}

class _Stage extends StatelessWidget {
  const _Stage(this.animal, this.picture, this.calling);

  final Animal animal;
  final StagePicture picture;
  final bool calling;

  StageModel _model() {
    final model = StageModel(), levels = levelsOf(animal);
    if (calling) model.call(levels);
    // The loudest moment, or the end of the first second.
    var loudest = 1.0, most = 0.0;
    for (var at = .2; calling && at < levels.seconds; at += 1 / 30) {
      if (levels.at(at) > most) (loudest, most) = (at, levels.at(at));
    }
    for (var time = 0.0; time < loudest; time += 1 / 60) {
      model.tick(1 / 60);
    }
    return model;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, room) {
          final model = _model(), scene = Scene.of(animal);
          final place = StageLayout(
            room.biggest,
            const EdgeInsets.only(top: 24),
            boxOf(animal),
            TextDirection.ltr,
          );
          return ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Backdrop(scene),
                CustomPaint(
                    painter: VoicePainter(model: model, animal: place.animal)),
                CustomPaint(
                  painter: AnimalPainter(
                    model: model,
                    picture: picture,
                    box: boxOf(animal),
                    move: moveOf(animal),
                    scene: scene,
                    place: place.animal,
                  ),
                ),
                CustomPaint(
                  painter: ForegroundPainter(
                    model: model,
                    scene: scene,
                    animal: place.animal,
                    size: place.size,
                  ),
                ),
                for (final button in [
                  place.back,
                  place.heart,
                  place.name,
                  ...place.tools,
                  place.paw,
                  place.previous,
                  place.next,
                ])
                  Positioned.fromRect(
                    rect: button,
                    child: const ColoredBox(color: Color(0x66B9773A)),
                  ),
                Positioned(
                  bottom: 0,
                  child: Text(animal.name,
                      style:
                          const TextStyle(fontSize: 26, color: Colors.white)),
                ),
              ],
            ),
          );
        },
      );
}
