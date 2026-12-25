import 'dart:math';

import 'package:flutter/foundation.dart';

/// Which animals of a home hide and which have come out. Advanced once per
/// frame by [tick]; the painters listen to it and only read.
class HomeModel extends ChangeNotifier {
  /// How long a found animal waits before it comes out: until the page that
  /// covered its home is gone.
  static const double _wait = .35;

  /// How much later the next one follows.
  static const double _apart = .3;
  static const double _jump = .6;

  double _time = 0;
  bool _calm = false;

  final Set<int> _hidden = {};

  /// When the jump of an animal begins, for those that are not out yet.
  final Map<int, double> _jumps = {};

  /// Seconds the home has been open; the animals breathe by it.
  double get time => _time;

  /// Reduced motion: nobody breathes or jumps, and time stands still.
  bool get calm => _calm;
  set calm(bool value) {
    _calm = value;
    if (value) _jumps.clear();
  }

  /// Tells where the animal [id] is. One that hid when it was last seen here
  /// and is [found] now comes out.
  void show(int id, {required bool found}) {
    if (!found) {
      _hidden.add(id);
    } else if (_hidden.remove(id) && !_calm) {
      _jumps[id] = _jumps.values
          .fold(_time + _wait, (begin, other) => max(begin, other + _apart));
    }
  }

  /// How far the animal [id] has come out: 0 hidden, 1 in the open.
  double out(int id) {
    if (_hidden.contains(id)) return 0;
    final begin = _jumps[id];
    return begin == null ? 1 : ((_time - begin) / _jump).clamp(0, 1);
  }

  /// Moves everything on by [seconds], but never by more than a twentieth.
  void tick(double seconds) {
    if (_calm || seconds <= 0) return;
    _time += min(seconds, .05);
    _jumps.removeWhere((_, begin) => _time >= begin + _jump);
    notifyListeners();
  }
}
