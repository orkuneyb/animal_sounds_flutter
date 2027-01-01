import 'dart:async';

import 'package:animal_sounds_flutter/utils/shared_preferences/sp_manager.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'sound_focus.dart';
import 'sound_stopper.dart';
import 'voices.dart';

/// Reads a text of the app aloud: with the recorded voice, see [Voices], and
/// with the voice of the device only where there is no recording.
///
/// Not every device has a voice, and not every voice tells when it is done:
/// [read] ends after its limit at the latest.
class NameReader {
  static const Duration limit = Duration(seconds: 4);

  /// Who has not begun by then has no voice. The slowest first word measured
  /// came after two seconds.
  static const Duration patience = Duration(seconds: 3);

  Recording? _recording;

  /// Made anew for every text: the voice tells only the one made last when it
  /// is done, and other pages make their own.
  FlutterTts? _voice;

  /// Held while the voice of the device reads; a recording has its own.
  SoundFocus? _focus;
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
    unawaited(_say(name, language, reading));
    await reading.future.timeout(limit, onTimeout: () {});
    if (identical(_reading, reading)) stop();
  }

  Future<void> _say(
      String name, String language, Completer<void> reading) async {
    final recording = await Voices.recordingOf(name, language);
    if (recording != null) {
      final volume = await SPManager.getAnimalSoundLevel();
      if (reading.isCompleted) return;
      _recording = recording;
      if (await recording.play(volume)) return _end(reading);
      // This device cannot play it.
    }
    if (reading.isCompleted) return;
    await _sayByDevice(name, language, reading);
  }

  Future<void> _sayByDevice(
      String name, String language, Completer<void> reading) async {
    final focus = await SoundFocus.take(() {
      if (identical(_reading, reading)) stop();
    });
    if (reading.isCompleted) return focus?.leave();
    // The phone rings.
    if (focus == null) return _end(reading);
    _focus = focus;
    _silent = Timer(patience, () => _end(reading));
    try {
      final voice = _voice = FlutterTts()
        ..setStartHandler(() => _silent?.cancel())
        ..setCompletionHandler(() => _end(reading))
        ..setErrorHandler((_) => _end(reading));
      // It would read with the voice of another language, or spell the letters.
      if (await voice.setLanguage(language) == 0) return _end(reading);
      await voice.setSpeechRate(.45);
      await voice.setVolume(await SPManager.getAnimalSoundLevel());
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
    _focus?.leave();
    _focus = null;
    SoundStopper.remove(stop);
    _end(reading);
    _recording?.stop();
    _recording = null;
    _voice?.stop().catchError((Object _) {});
    _voice = null;
  }

  /// Silent for good; the page calls this when it is left.
  void dispose() => stop();
}
