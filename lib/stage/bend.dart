import 'dart:math';

import 'stage_facts.dart';
import 'stage_model.dart';

/// Bends the single picture of an animal like rubber: feet, branch or hand
/// stay, the chest breathes, the head leans and pushes forward with the voice.
///
/// Places are in heights of the animal: [x] to the right of its middle, [y]
/// up from its feet.
class Bend {
  Bend(this._model, this._move, {this.swims = false});

  final StageModel _model;
  final StageMove _move;

  /// A floating animal in the water, not in the air.
  final bool swims;

  /// How far a floating animal is above the ground.
  static const double height = .07;

  /// The result of [bend].
  double x = 0, y = 0;

  late double _breath, _sway, _voice, _tremble, _lift, _land;

  /// Takes the state of the model for this frame.
  void update() {
    final time = _model.calm ? 0.0 : _model.time;
    _voice = _model.calm ? 0 : _model.level;
    _breath = sin(time * 2 * pi * .32);
    _sway = sin(time * 2 * pi * .17);
    _tremble = sin(time * 2 * pi * 17) * _voice;
    _lift = _model.lift;
    _land = _model.land;
  }

  /// Where the point [side] beside the middle and [up] above the feet is now.
  void bend(double side, double up) {
    switch (_move) {
      case StageMove.stands:
        _stand(side, up);
      case StageMove.perches:
        _perch(side, up);
      case StageMove.hangs:
        _hang(side, up);
      case StageMove.drifts:
        _drift(side, up);
      case StageMove.floats:
        _float(side, up);
    }
  }

  void _stand(double side, double up) {
    final chest = exp(-pow((up - .38) / .24, 2)), head = _rise(.42, .95, up);
    final grow = 1 + _voice * .07;
    x = side *
            (1 +
                .022 * _breath * chest +
                .10 * _voice * head -
                .06 * _lift +
                .09 * _land) *
            grow +
        (.018 * _sway + .030 * _voice + .0035 * _tremble) * head;
    y = up *
            (1 +
                .012 * _breath +
                .05 * _voice * head +
                .07 * _lift -
                .10 * _land) *
            grow +
        .004 * _tremble * head +
        .10 * _lift;
  }

  /// The branch, the lowest part of the picture, never moves.
  void _perch(double side, double up) {
    final free = _rise(.18, .55, up), head = _rise(.45, .95, up);
    x = side * (1 + (.018 * _breath + .10 * _voice - .05 * _lift) * free) +
        (.022 * _sway + .035 * _voice + .0035 * _tremble) * head;
    y = up * (1 + (.012 * _breath + .06 * _voice + .09 * _lift) * free) +
        .004 * _tremble * head;
  }

  /// Around the hand, the highest point of the picture.
  void _hang(double side, double up) {
    final angle = .07 * _sway + .05 * _breath + .10 * _lift + .02 * _tremble;
    final down = (1 - up) * (1 + .05 * _voice);
    final wide = side * (1 + .06 * _voice);
    x = wide * cos(angle) + down * sin(angle);
    y = 1 - down * cos(angle) + wide * sin(angle);
  }

  /// The water at the lower edge stays, the animal rises out of it.
  void _drift(double side, double up) {
    final free = _rise(.05, .40, up);
    x = side * (1 + (.012 * _breath + .06 * _voice) * free) +
        (.020 * _sway + .020 * _voice + .002 * _tremble) * free;
    y = up +
        (.018 * _breath + .06 * _voice * up + .08 * _lift + side * .03 * _sway) *
            free;
  }

  void _float(double side, double up) {
    final time = _model.calm ? 0.0 : _model.time;
    final outer = _rise(.12, .45, side.abs());
    if (swims) {
      // A wave runs through the body.
      x = side * (1 + .05 * _voice) + .03 * _sway;
      y = up + .022 * sin(time * 4 - side * 5) * (.4 + outer);
    } else {
      x = side * (1 - .07 * outer * sin(time * 22).abs()) + .03 * _sway;
      y = up + .02 * outer * sin(time * 22);
    }
    x += .025 * _voice * up;
    y = (y - .5) * (1 + .08 * _voice) +
        .5 +
        height +
        .025 * _breath +
        .10 * _lift +
        .004 * _tremble;
  }

  /// 0 up to [from], 1 from [to] on, smooth in between.
  static double _rise(double from, double to, double at) {
    final t = ((at - from) / (to - from)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }
}
