import 'package:flutter/foundation.dart';

import '../models/animal.dart';

part 'stage_facts.g.dart';

/// The part of its square picture that an animal fills, in fractions.
@immutable
class StageBox {
  const StageBox(this.left, this.top, this.right, this.bottom);

  final double left, top, right, bottom;

  double get width => right - left;
  double get height => bottom - top;
  double get middle => (left + right) / 2;
}

/// How an animal moves on the stage. It follows from how it was drawn.
enum StageMove {
  /// On its own feet: breathes, hops and leans into its call.
  stands,

  /// On a branch that is part of the picture, or with claws bent around one
  /// that is not: what it holds on to stays where it is, behind a bush.
  perches,

  /// By one arm from above: swings.
  hangs,

  /// In water that is part of the picture: rises and sinks a little.
  drifts,

  /// Flies or swims: never touches the ground.
  floats,
}

/// The animals that do not stand on their own feet.
const Map<String, StageMove> specialMoves = {
  'monkey': StageMove.perches,
  'owl': StageMove.perches,
  'koala': StageMove.perches,
  'parrot': StageMove.perches,
  'canary': StageMove.perches,
  'woodpecker': StageMove.perches,
  'kingfisher': StageMove.perches,
  'chameleon': StageMove.perches,
  'nightingale': StageMove.perches,
  'squirrel_monkey': StageMove.perches,
  'tarsier': StageMove.perches,
  'cockatoo': StageMove.perches,
  'toucan': StageMove.perches,
  'budgerigar': StageMove.perches,
  'starling': StageMove.perches,
  'cuckoo': StageMove.perches,
  'hoopoe': StageMove.perches,
  'chaffinch': StageMove.perches,
  'song_thrush': StageMove.perches,
  'gibbon': StageMove.hangs,
  'dolphin': StageMove.drifts,
  'whale': StageMove.drifts,
  'swan': StageMove.drifts,
  'bee': StageMove.floats,
  'wasp': StageMove.floats,
  'butterfly': StageMove.floats,
  'dragonfly': StageMove.floats,
  'sea_turtle': StageMove.floats,
  'clownfish': StageMove.floats,
  'shark': StageMove.floats,
  'seahorse': StageMove.floats,
};

/// How loud a sound is while it plays, so that the animal can move with it.
@immutable
class CallLevels {
  const CallLevels(this._digits);

  final String _digits;

  static const _perSecond = 30;

  double get seconds => _digits.length / _perSecond;

  /// From 0 (silent) to 1 (the loudest part); 0 before and after the sound.
  double at(double second) {
    final place = second * _perSecond;
    if (place < 0 || place >= _digits.length) return 0;
    return int.parse(_digits[place.floor()], radix: 36) / 35;
  }
}

StageBox boxOf(Animal animal) => stageBoxes[animal.name]!;

/// Silent for an animal whose sound was not measured.
CallLevels levelsOf(Animal animal) =>
    CallLevels(stageCalls[animal.name] ?? '');

StageMove moveOf(Animal animal) =>
    specialMoves[animal.name] ?? StageMove.stands;
