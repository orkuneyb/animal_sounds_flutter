import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The recorded voice: which texts it has read, and where.
///
/// The recordings lie among the assets of Android, one folder for each
/// language, so that Google Play gives a phone only its own; see `Voices.kt`.
/// The `index.json` of a folder names a recording for each text, by the text
/// itself. A text that was changed after its recording is therefore not found,
/// and nobody hears words that no longer stand on the screen. The files are
/// made with `tool/voice`; `test/voices_test.dart` says which are missing.
class Voices {
  Voices._();

  /// The languages that were recorded, by now all of the app. One of them that
  /// is not on the phone is asked for at Google Play.
  static const Set<String> recorded = {
    'tr', 'en', 'es', 'de', 'pt', 'ru', 'hi', 'ar', //
  };

  @visibleForTesting
  static const MethodChannel channel =
      MethodChannel('com.devork.animalsounds/voices');

  static final Map<String, Map<String, String>> _indexes = {};

  /// Reads the index of [language], so that the first text need not wait, or
  /// fetches its recordings in the background. To be called again when there
  /// may be a network by now; costs nothing once the recordings are there.
  static Future<void> prepare(String language) async {
    if (!recorded.contains(language)) return;
    if (_indexes[language]?.isNotEmpty ?? false) return;
    channel.setMethodCallHandler(_onCall);
    final index = _indexes[language] = await _load(language);
    if (index.isEmpty) unawaited(_ask('fetch', {'language': language}));
  }

  /// A language has arrived: look again for those that were missing.
  static Future<void> _onCall(MethodCall call) async {
    if (call.method == 'arrived') {
      _indexes.removeWhere((_, index) => index.isEmpty);
    }
  }

  /// The recording of exactly this [text], or null.
  static Future<Recording?> recordingOf(String text, String language) async {
    if (!_indexes.containsKey(language)) await prepare(language);
    final name = _indexes[language]?[text];
    return name == null ? null : Recording._(language, name);
  }

  /// Gives tests the [indexes] by language.
  @visibleForTesting
  static void setForTest(Map<String, Map<String, String>> indexes) {
    _indexes
      ..clear()
      ..addAll(indexes);
  }

  static Future<Map<String, String>> _load(String language) async {
    final index = await _ask('index', {'language': language});
    return index == null
        ? const {}
        : (jsonDecode(index) as Map).cast<String, String>();
  }

  /// Null as well when there is nobody to ask, as in tests.
  static Future<String?> _ask(
      String method, Map<String, Object> arguments) async {
    try {
      return await channel.invokeMethod<String>(method, arguments);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

/// One recording of the voice. Android plays it where it lies in the package
/// of the app, without a copy, and only one at a time.
class Recording {
  Recording._(this.language, this.name);

  final String language;

  /// The file in the folder of the [language], without its ending.
  final String name;

  static int _count = 0;
  final int _id = ++_count;

  /// Reads it at this [volume]. Completes when it is over, also when it was
  /// stopped; with false if this device cannot play it.
  Future<bool> play(double volume) async {
    final end = await Voices._ask('play', {
      'id': _id,
      'language': language,
      'name': '$name.ogg',
      'volume': volume,
    });
    return end == 'ended' || end == 'stopped';
  }

  /// Silent at once. Leaves another recording alone that plays by now.
  Future<void> stop() => Voices._ask('stop', {'id': _id});
}
