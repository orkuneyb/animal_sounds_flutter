import 'package:flutter/services.dart';

/// The right to be heard, for one sound; see `SoundFocus.kt`.
///
/// Whoever plays takes it first. A call, or something else that plays, takes
/// it away, and the sound must then stop: audioplayers itself would only pause
/// and go on after the call, when nobody expects it any more.
class SoundFocus {
  SoundFocus._(this._onLost);

  static const MethodChannel _channel =
      MethodChannel('com.devork.animalsounds/focus');

  /// Everyone gets a number of their own, so that news about an older sound
  /// never reaches a newer one.
  static int _count = 0;
  static final Map<int, SoundFocus> _held = {};

  final VoidCallback _onLost;
  final int _id = ++_count;

  /// Null while the phone rings or is in a call; nothing may be played then.
  /// [onLost] is called once if the sound is taken away later.
  static Future<SoundFocus?> take(VoidCallback onLost) async {
    _channel.setMethodCallHandler(_onCall);
    final focus = SoundFocus._(onLost);
    _held[focus._id] = focus;
    bool granted;
    try {
      granted = await _channel.invokeMethod<bool>('take', focus._id) ?? true;
    } on PlatformException {
      granted = true;
    } on MissingPluginException {
      granted = true;
    }
    if (granted) return focus;
    _held.remove(focus._id);
    return null;
  }

  static Future<void> _onCall(MethodCall call) async {
    if (call.method == 'lost') _held.remove(call.arguments)?._onLost();
  }

  /// The sound is over.
  void leave() {
    if (_held.remove(_id) == null) return;
    _channel.invokeMethod<void>('leave', _id).catchError((Object _) {});
  }
}
