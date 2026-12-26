import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import 'sound_stopper.dart';

/// Says the name of an animal with the voice of the device.
///
/// Not every device has a voice, and not every voice tells when it is done:
/// [read] ends after [limit] at the latest.
class NameReader {
  static const Duration limit = Duration(seconds: 4);

  /// Who has not begun by then has no voice. The slowest first word measured
  /// came after two seconds.
  static const Duration patience = Duration(seconds: 3);

  /// Made anew for every text: the voice tells only the one made last when it
  /// is done, and other pages make their own.
  FlutterTts? _voice;
  Completer<void>? _reading;
  Timer? _silent;

  /// Says [name], or a longer text within its own [limit], in the [language]
  /// with this code. Completes when it was said, was stopped or cannot be said.
  Future<void> read(String name, String language,
      {Duration limit = NameReader.limit}) async {
    stop();
    // Left while the text still waited for its turn.
    if (!SoundStopper.appOnScreen) return;
    final reading = _reading = Completer<void>();
    SoundStopper.add(stop);
    _silent = Timer(patience, () => _end(reading));
    unawaited(_say(name, language, reading));
    await reading.future.timeout(limit, onTimeout: () {});
    if (identical(_reading, reading)) stop();
  }

  Future<void> _say(
      String name, String language, Completer<void> reading) async {
    try {
      final voice = _voice = FlutterTts()
        ..setStartHandler(() => _silent?.cancel())
        ..setCompletionHandler(() => _end(reading))
        ..setErrorHandler((_) => _end(reading));
      await voice.setLanguage(language);
      await voice.setSpeechRate(.45);
      await voice.setVolume(1);
      await voice.setPitch(1.05);
      // Stopped while the voice was made ready.
      if (reading.isCompleted) return;
      // A device without a voice answers with 0 and says nothing.
      if (await voice.speak(name) == 0) _end(reading);
    } catch (_) {
      _end(reading);
    }
  }

  void _end(Completer<void> reading) {
    if (!reading.isCompleted) reading.complete();
  }

  /// Silent at once. Does nothing while nothing is said.
  void stop() {
    final reading = _reading;
    if (reading == null) return;
    _reading = null;
    _silent?.cancel();
    SoundStopper.remove(stop);
    _end(reading);
    _voice?.stop().catchError((Object _) {});
  }
}
