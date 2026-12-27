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

  /// The languages that were recorded. One of them that is not on the phone is
  /// asked for at Google Play.
  static const Set<String> recorded = {'tr'};

  @visibleForTesting
  static const MethodChannel channel =
      MethodChannel('com.devork.animalsounds/voices');

  static final Map<String, Map<String, String>> _indexes = {};

  /// Reads the index of [language], so that the first text need not wait, or
  /// fetches its recordings in the background.
  static Future<void> prepare(String language) async {
    if (_indexes[language]?.isNotEmpty ?? false) return;
    channel.setMethodCallHandler(_onCall);
    final index = await _load(language);
    _indexes[language] = index;
    if (index.isEmpty && recorded.contains(language)) {
      unawaited(_ask<void>('fetch', language));
    }
  }

  /// The file with the recording of exactly this [text], or null.
  static Future<String?> recordingOf(String text, String language) async {
    if (!_indexes.containsKey(language)) await prepare(language);
    final name = _indexes[language]![text];
    return name == null
        ? null
        : _ask<String>('file', language, {'name': '$name.ogg'});
  }

  /// Gives tests the [indexes] by language.
  @visibleForTesting
  static void setForTest(Map<String, Map<String, String>> indexes) => _indexes
    ..clear()
    ..addAll(indexes);

  /// A language has arrived: look again for those that were missing.
  static Future<void> _onCall(MethodCall call) async {
    if (call.method == 'arrived') {
      _indexes.removeWhere((_, index) => index.isEmpty);
    }
  }

  static Future<Map<String, String>> _load(String language) async {
    final index = await _ask<String>('index', language);
    return index == null
        ? const {}
        : (jsonDecode(index) as Map).cast<String, String>();
  }

  /// Null as well when there is nobody to ask, as in tests.
  static Future<T?> _ask<T>(String method, String language,
      [Map<String, String> more = const {}]) async {
    try {
      return await channel
          .invokeMethod<T>(method, {'language': language, ...more});
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
