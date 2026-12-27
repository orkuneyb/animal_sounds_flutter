import 'dart:async';

import 'package:animal_sounds_flutter/services/sound_focus.dart';
import 'package:animal_sounds_flutter/services/sound_stopper.dart';
import 'package:animal_sounds_flutter/utils/shared_preferences/sp_manager.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Plays one animal sound at a time, at the volume chosen in Settings.
///
/// Every screen with an animal sound uses this, so all of them behave alike:
/// a new sound replaces the old one, [stop] also cancels a sound that is
/// still loading, and nothing plays while the app is in the background or the
/// phone rings. A call ends a sound; it does not go on afterwards.
///
/// Usage: create it with the page, call [play] with `animal.soundPath`, and
/// call [dispose] in the page's dispose.
class SoundPlayer {
  SoundPlayer({this.onPlayingChanged});

  /// Told when a sound starts and when it ends or is stopped. Never called
  /// after [dispose].
  final ValueChanged<bool>? onPlayingChanged;

  /// Created with the first sound, so an unused player costs nothing.
  AudioPlayer? _player;
  bool _isPlaying = false;
  bool _disposed = false;

  /// Number of the newest [play] or [stop]; an older one that is still
  /// waiting for the plugin sees that it was overtaken and gives up.
  int _request = 0;

  /// Completes with true when the current sound reaches its end and with
  /// false when it is stopped or replaced first.
  Completer<bool>? _ended;

  /// Held while a sound plays.
  SoundFocus? _focus;

  bool get isPlaying => _isPlaying;

  /// The end of the sound started last: true when it was heard to its end,
  /// false when it was stopped or replaced. False without a sound.
  Future<bool> get ended => _ended?.future ?? Future.value(false);

  /// Unpacks the sound at [soundPath], so that [play] has less to do. One that
  /// is ready already costs nothing.
  static Future<void> prepare(String soundPath) async {
    try {
      await AudioCache.instance.load(soundPath.replaceFirst('assets/', ''));
    } catch (error) {
      debugPrint('Preparing a sound failed: $error');
    }
  }

  /// Plays the bundled sound at [soundPath] (`assets/animal_sounds/...`).
  ///
  /// Returns true once it plays, false when it could not start or was
  /// stopped or replaced before it did.
  Future<bool> play(String soundPath) async {
    final asset = soundPath.replaceFirst('assets/', '');
    return _start(
      AssetSource(asset),
      // Unpacked before the player is touched, so that a slow first load can
      // never end up on top of a sound asked for later.
      prepare: (player) => player.audioCache.load(asset),
      volume: SPManager.getAnimalSoundLevel,
    );
  }

  /// Plays a sound file on the device, such as the child's own recording, at
  /// full volume. Returns the same as [play].
  Future<bool> playFile(String path) =>
      _start(DeviceFileSource(path), volume: () async => 1.0);

  /// Plays the sound at [soundPath] and waits for its end, but never longer
  /// than [limit]; a longer sound is then stopped. Returns false when it
  /// could not start or was stopped or replaced.
  Future<bool> playToEnd(
    String soundPath, {
    Duration limit = const Duration(seconds: 6),
  }) async {
    if (!await play(soundPath)) return false;
    return _ended!.future.timeout(limit, onTimeout: () async {
      await stop();
      return true;
    });
  }

  Future<bool> _start(
    Source source, {
    required Future<double> Function() volume,
    Future<void> Function(AudioPlayer player)? prepare,
  }) async {
    if (_disposed || !SoundStopper.appOnScreen) return false;
    final request = ++_request;
    _finish(reachedEnd: false);
    final player = _player ??= _create();
    try {
      await player.stop();
      await prepare?.call(player);
      final level = await volume();
      // Overtaken: it must not take the focus from the newer one.
      if (request != _request) return false;
      // A newer sound of this player takes it from this one, too.
      final focus = await SoundFocus.take(() {
        if (request == _request) stop();
      });
      if (request != _request) {
        focus?.leave();
        return false;
      }
      _keep(focus);
      if (focus == null) {
        _setPlaying(false);
        return false;
      }
      _ended = Completer<bool>();
      _setPlaying(true);
      await player.play(source, volume: level);
      return request == _request;
    } catch (error) {
      debugPrint('Playing a sound failed: $error');
      if (request == _request) {
        _keep(null);
        _finish(reachedEnd: false);
        _setPlaying(false);
      }
      return false;
    }
  }

  /// Stops the sound, or cancels it if it has not started yet.
  ///
  /// [onPlayingChanged] is told a moment later, so this is safe to call while
  /// a page is being taken down.
  Future<void> stop() async {
    final player = _player;
    if (_disposed || player == null) return;
    final request = ++_request;
    _keep(null);
    _finish(reachedEnd: false);
    try {
      await player.stop();
    } catch (error) {
      debugPrint('Stopping a sound failed: $error');
    }
    if (request == _request) _setPlaying(false);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _request++;
    _keep(null);
    _finish(reachedEnd: false);
    SoundStopper.remove(stop);
    _player?.dispose();
  }

  AudioPlayer _create() {
    SoundStopper.add(stop);
    return AudioPlayer()
      // Asks for no focus itself, see [SoundFocus]. With this call the plugin
      // also sets the audio mode of the phone; Android refuses that, because the
      // app does not have MODIFY_AUDIO_SETTINGS. Keep it so.
      ..setAudioContext(AudioContext(
        android: const AudioContextAndroid(audioFocus: AndroidAudioFocus.none),
      ))
      // No screen shows the position; do not ask for it on every frame.
      ..positionUpdater = null
      ..onPlayerComplete.listen(
        (_) => _onEnded(reachedEnd: true),
        // A file the device cannot play; without this the error would count
        // as a crash.
        onError: (Object _) => _onEnded(reachedEnd: false),
      );
  }

  void _onEnded({required bool reachedEnd}) {
    _keep(null);
    _finish(reachedEnd: reachedEnd);
    _setPlaying(false);
  }

  /// Holds [focus] in place of the one before.
  void _keep(SoundFocus? focus) {
    _focus?.leave();
    _focus = focus;
  }

  void _finish({required bool reachedEnd}) {
    final ended = _ended;
    if (ended != null && !ended.isCompleted) ended.complete(reachedEnd);
  }

  void _setPlaying(bool playing) {
    if (_disposed || _isPlaying == playing) return;
    _isPlaying = playing;
    onPlayingChanged?.call(playing);
  }
}
