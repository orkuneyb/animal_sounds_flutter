import 'package:animal_sounds_flutter/services/ad_breaks.dart';
import 'package:flutter/foundation.dart';

/// Notes what the pages report. With [hold] every break is an ad that stays
/// on the screen until [close].
class FakeAdBreaks implements AdBreaks {
  FakeAdBreaks({this.hold = false});

  final bool hold;
  int animals = 0;
  int games = 0;

  /// How many breaks were offered.
  int offered = 0;
  bool _open = false;
  VoidCallback? _then;

  @override
  void animalShown() => animals++;

  @override
  void gameFinished() => games++;

  int paintings = 0;

  @override
  void paintingFinished() => paintings++;

  /// The animals whose sounds were reported.
  final List<int> sounds = [];

  @override
  void soundStarted(int animal) => sounds.add(animal);

  /// What [adWaits] answers.
  bool waiting = false;

  @override
  bool get adWaits => waiting;

  /// What [roundOver] answers, and how often it was asked.
  bool over = false;
  int roundsAsked = 0;
  int roundsEnded = 0;

  @override
  bool get roundOver {
    roundsAsked++;
    return over;
  }

  @override
  void roundEnded() => roundsEnded++;

  @override
  bool get adOpens => _open;

  @override
  void take({VoidCallback? then}) {
    offered++;
    _open = hold;
    hold ? _then = then : then?.call();
  }

  void close() {
    _open = false;
    _then?.call();
    _then = null;
  }
}
