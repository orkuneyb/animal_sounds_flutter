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
  VoidCallback? _then;

  @override
  void animalShown() => animals++;

  @override
  void gameFinished() => games++;

  @override
  bool get adOpens => _then != null;

  @override
  void take({VoidCallback? then}) {
    offered++;
    hold ? _then = then : then?.call();
  }

  void close() {
    _then?.call();
    _then = null;
  }
}
