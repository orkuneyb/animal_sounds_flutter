import 'dart:math';

import 'package:flutter/foundation.dart';

import 'stage_facts.dart';

/// Everything on the stage that moves. Advanced once per frame by [tick];
/// the painters listen to it and only read.
class StageModel extends ChangeNotifier {
  /// More than this would cost frames and not be seen.
  static const int mostBits = 60;

  final Random _random = Random(4);

  double _time = 0, _level = 0, _wind = 0, _hop = 0;
  double _sinceBit = 0, _sinceRing = 0;

  /// How far the call is, or null while the animal is silent.
  double? _heard;
  CallLevels _levels = const CallLevels('');

  /// Dust, leaves and seeds in the air.
  final List<Bit> bits = [];

  /// Waves of the voice, each from 0 (at the mouth) to 1 (gone).
  final List<double> rings = [];

  bool _calm = false;

  /// Reduced motion: nothing hops, sways or flies. Only [level] is left, for
  /// a still ring of light.
  bool get calm => _calm;
  set calm(bool value) {
    if (value == _calm) return;
    _calm = value;
    if (!value) return;
    _hop = _wind = 0;
    bits.clear();
    rings.clear();
  }

  /// Seconds the stage has been open, without the time in the background.
  double get time => _time;

  /// How loud the voice is right now, smoothed, from 0 to 1.
  double get level => _level;

  /// [level], but slow like grass that gives way, from 0 to 1.
  double get wind => _wind;

  bool get calling => _heard != null;

  /// The height of the hop, from 0 to 1.
  double get lift => 4 * _hop * (1 - _hop);

  /// How much the animal gives in while it lands, from 0 to 1.
  double get land => _hop > 0 && _hop < .22 ? sin(_hop / .22 * pi) : 0;

  /// The answer to a finger, at once and before the sound has started.
  void hop() {
    if (_calm) return;
    _hop = 1;
    for (var i = 0; i < 16; i++) {
      final side = i.isEven ? 1 : -1;
      _add(Bit(
        BitKind.dust,
        x: side * (.10 + _random.nextDouble() * .25),
        y: 0,
        vx: side * (.25 + _random.nextDouble() * .5),
        vy: -.10 - _random.nextDouble() * .28,
        life: .7 + _random.nextDouble() * .6,
        size: .03 + _random.nextDouble() * .05,
      ));
    }
  }

  /// The sound with these [levels] starts now.
  void call(CallLevels levels) {
    _levels = levels;
    _heard = 0;
  }

  /// The sound was stopped.
  void hush() => _heard = null;

  /// Moves everything on by [seconds], but never by more than a twentieth:
  /// after a pause the stage goes on where it was.
  void tick(double seconds) {
    final step = min(seconds, .05);
    if (step <= 0) return;
    _time += step;
    _listen(step);
    if (!_calm) {
      _wind += (_level - _wind) * min(1, step * 5);
      _hop = max(0, _hop - step * 2);
      _moveRings(step);
      _moveBits(step);
    }
    notifyListeners();
  }

  void _listen(double step) {
    var target = 0.0;
    if (_heard case final heard?) {
      final now = heard + step;
      if (now < _levels.seconds) {
        target = _levels.at(now);
        _heard = now;
      } else {
        _heard = null;
      }
    }
    _level += (target - _level) * min(1, step * 20);
  }

  void _moveRings(double step) {
    for (var i = 0; i < rings.length; i++) {
      rings[i] += step * .85;
    }
    rings.removeWhere((ring) => ring >= 1);
    _sinceRing += step;
    if (_level > .45 && _sinceRing > .17) {
      _sinceRing = 0;
      rings.add(0);
    }
  }

  void _moveBits(double step) {
    _sinceBit += step;
    if (_sinceBit > .06) {
      _sinceBit = 0;
      if (_level > .4) {
        _blowAway();
      } else if (_random.nextDouble() < .22) {
        _add(Bit(
          BitKind.seed,
          x: -.9 + _random.nextDouble() * 1.8,
          y: -.1 - _random.nextDouble() * .9,
          vx: .05 + _random.nextDouble() * .06,
          vy: -.03 + _random.nextDouble() * .04,
          life: 3 + _random.nextDouble() * 2,
          size: .010,
        ));
      }
    }
    for (final bit in bits) {
      bit._move(step);
    }
    bits.removeWhere((bit) => bit.age >= 1);
  }

  void _blowAway() {
    final side = _random.nextBool() ? 1 : -1;
    _add(Bit(
      _random.nextDouble() < .45 ? BitKind.leaf : BitKind.dust,
      x: side * (.2 + _random.nextDouble() * .4),
      y: -_random.nextDouble() * .5,
      vx: side * (.5 + _random.nextDouble() * .9),
      vy: -.25 + _random.nextDouble() * .3,
      life: .9 + _random.nextDouble() * .8,
      size: .02 + _random.nextDouble() * .025,
    ));
  }

  void _add(Bit bit) {
    if (bits.length < mostBits) bits.add(bit);
  }
}

enum BitKind { dust, leaf, seed }

/// Something small in the air. Places and speeds are in heights of the
/// animal, from its feet, upwards negative.
class Bit {
  Bit(
    this.kind, {
    required this.x,
    required this.y,
    required double vx,
    required double vy,
    required this.life,
    required this.size,
  })  : _vx = vx,
        _vy = vy;

  final BitKind kind;
  double x, y;
  double _vx, _vy;

  /// Seconds until it is gone.
  final double life;
  final double size;
  double _seconds = 0;

  /// From 0 (new) to 1 (gone).
  double get age => _seconds / life;

  /// Leaves turn while they fly.
  double get turn => _seconds * 5 + size * 90;

  void _move(double step) {
    _seconds += step;
    x += _vx * step;
    y += _vy * step;
    _vx *= 1 - step * .9;
    if (kind == BitKind.leaf) _vy += step * .35;
    if (kind == BitKind.dust) _vy *= 1 - step * 1.4;
  }
}
