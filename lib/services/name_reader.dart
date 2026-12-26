import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import 'sound_stopper.dart';

/// Says the name of an animal with the voice of the device.
///
/// Not every device has a voice, and not every voice tells when it is done:
/// [read] ends after [limit] at the latest.
class NameReader {
  static const Duration limit = Duration(seconds: 4);

  final FlutterTts _voice = FlutterTts();
  String? _language;
  Completer<void>? _reading;

  /// Says [name] in the [language] with this code. Completes when it was
  /// said, was stopped or cannot be said.
  Future<void> read(String name, String language) async {
    stop();
    final reading = _reading = Completer<void>();
    SoundStopper.add(stop);
    unawaited(_say(name, language, reading));
    await reading.future.timeout(limit, onTimeout: () {});
    if (identical(_reading, reading)) stop();
  }

  Future<void> _say(
      String name, String language, Completer<void> reading) async {
    try {
      if (_language != language) {
        await _voice.setLanguage(language);
        await _voice.setSpeechRate(.45);
        await _voice.setVolume(1);
        await _voice.setPitch(1.05);
        _language = language;
      }
      // Stopped while the voice was made ready.
      if (reading.isCompleted) return;
      _voice.setCompletionHandler(() => _end(reading));
      _voice.setErrorHandler((_) => _end(reading));
      // A device without a voice answers with 0 and says nothing.
      if (await _voice.speak(name) == 0) _end(reading);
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
    SoundStopper.remove(stop);
    _end(reading);
    _voice.stop().catchError((Object _) {});
  }
}
