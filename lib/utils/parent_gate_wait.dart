import 'package:flutter/foundation.dart';

/// The time in which the parent gate takes no answer after a wrong one, so a
/// child cannot go on tapping until one of the four answers is right.
///
/// All gates of the app share one wait. It is kept in memory only: nothing is
/// written to the phone, and it is gone when the app is closed.
class ParentGateWait {
  /// [elapsed] is a time that only runs forward. Without it a [Stopwatch] is
  /// used, because the clock of the phone can be set by hand.
  ParentGateWait({Duration Function()? elapsed})
    : _elapsed = elapsed ?? _stopwatch();

  static const _first = Duration(seconds: 10);
  static const _further = Duration(seconds: 30);

  /// The wait of every gate in the app.
  static ParentGateWait get shared => _shared;
  static ParentGateWait _shared = ParentGateWait();

  /// Gives a test a wait of its own.
  @visibleForTesting
  static set shared(ParentGateWait wait) => _shared = wait;

  final Duration Function() _elapsed;
  int _wrongAnswers = 0;
  Duration _end = Duration.zero;

  static Duration Function() _stopwatch() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  /// What is left of the wait, zero if an answer can be given.
  Duration get left {
    final left = _end - _elapsed();
    return left.isNegative ? Duration.zero : left;
  }

  void wrongAnswer() {
    _end = _elapsed() + (_wrongAnswers == 0 ? _first : _further);
    _wrongAnswers++;
  }

  void rightAnswer() {
    _wrongAnswers = 0;
    _end = Duration.zero;
  }
}
