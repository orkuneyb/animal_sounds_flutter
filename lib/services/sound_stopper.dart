import 'package:flutter/widgets.dart';

/// Silences the whole app at once.
///
/// Everything that makes or records sound (players, speech, the microphone)
/// adds its stop function while it is in use. All of them are called when the
/// app leaves the screen, and [stopAll] can be called before something loud
/// opens on top of the app, such as a full-screen ad.
///
/// Only hidden and paused count as leaving: the microphone permission dialog
/// makes the app merely inactive and must not stop the recording it is for.
class SoundStopper with WidgetsBindingObserver {
  SoundStopper._();

  static final SoundStopper _instance = SoundStopper._();
  static final Set<VoidCallback> _stops = {};

  /// Calls [stop] whenever the app must be silent, until [remove].
  static void add(VoidCallback stop) {
    if (_stops.isEmpty) WidgetsBinding.instance.addObserver(_instance);
    _stops.add(stop);
  }

  static void remove(VoidCallback stop) {
    if (_stops.remove(stop) && _stops.isEmpty) {
      WidgetsBinding.instance.removeObserver(_instance);
    }
  }

  static void stopAll() {
    for (final stop in _stops.toList()) {
      stop();
    }
  }

  /// False while the app is in the background, where nothing may start.
  static bool get appOnScreen => !_isOffScreen(
        WidgetsBinding.instance.lifecycleState,
      );

  static bool _isOffScreen(AppLifecycleState? state) =>
      state == AppLifecycleState.hidden || state == AppLifecycleState.paused;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isOffScreen(state)) stopAll();
  }
}
