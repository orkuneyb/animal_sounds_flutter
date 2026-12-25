import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart' show Offset;

import '../models/animal_traits.dart';
import 'map_layout.dart';
import 'walk.dart';

/// The planet as it turns. Its place on the walk is counted in homes and goes
/// on and on: one round further is the same home twelve places later.
class PlanetModel extends ChangeNotifier {
  PlanetModel({double start = 0})
      : _turn = start,
        top = ValueNotifier(start.round());

  /// As far as a throw goes at most.
  static const int _farthest = 3;

  /// The place on top of the planet, for what only changes with it.
  final ValueNotifier<int> top;

  double _turn;
  double _time = 0;
  bool _calm = false;

  Simulation? _way;
  double _since = 0;
  int _goal = 0;

  /// How far it is turned, in homes.
  double get turn => _turn;

  /// Whether it moves without a finger.
  bool get turning => _way != null;

  /// Seconds the map has been open; the animals hop by it.
  double get time => _time;

  AnimalHome get home => homeOf(top.value);

  static AnimalHome homeOf(int place) => walk[place % walk.length];

  /// Reduced motion: it jumps instead of turning, and no animal hops.
  bool get calm => _calm;
  set calm(bool value) {
    if (value == _calm) return;
    _calm = value;
    if (value && turning) _rest();
  }

  /// A finger pulls it by so many [homes] and holds it from now on.
  void drag(double homes) {
    _way = null;
    _set(_turn + homes);
  }

  /// The finger leaves it with this [speed], in homes a second.
  void letGo(double speed) {
    final far = (speed * .12).clamp(-_farthest, _farthest);
    _go((_turn + far).round(), speed.clamp(-20, 20).toDouble());
  }

  void turnTo(int place) => _go(place, 0);

  void _go(int place, double speed) {
    _goal = place;
    if (_calm) return _rest();
    _since = 0;
    _way = SpringSimulation(
      const SpringDescription(mass: 1, stiffness: 60, damping: 12),
      _turn,
      place.toDouble(),
      speed,
      tolerance: const Tolerance(distance: .0008, velocity: .008),
    );
  }

  void _rest() {
    _way = null;
    _set(_goal.toDouble());
  }

  void _set(double turn) {
    _turn = turn;
    top.value = turn.round();
    notifyListeners();
  }

  /// Moves everything on by [seconds], but never by more than a twentieth.
  void tick(double seconds) {
    if (_calm || seconds <= 0) return;
    final step = min(seconds, .05);
    _time += step;
    final way = _way;
    if (way == null) return notifyListeners();
    _since += step;
    way.isDone(_since) ? _rest() : _set(way.x(_since));
  }

  /// The place whose home is drawn at this [point] of the screen, or null in
  /// the sky and near the banner.
  int? placeAt(Offset point, MapLayout place) {
    final near = place.banner?.inflate(MapLayout.clearance);
    if (near != null && near.contains(point)) return null;
    final from = point - place.centre;
    final above = from.distance - place.radius;
    if (above > place.unit * .84 || above < -place.radius * .4) return null;
    final angle = atan2(from.dx, -from.dy);
    return (_turn + place.way * angle / MapLayout.slice).round();
  }

  @override
  void dispose() {
    top.dispose();
    super.dispose();
  }
}
