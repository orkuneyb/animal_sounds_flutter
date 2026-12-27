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

  @visibleForTesting
  static const MethodChannel channel =
      MethodChannel('com.devork.animalsounds/voices');

  static final Map<String, Map<String, String>> _indexes = {};

  /// Files that were unpacked in this run, by language and name.
  static final Map<String, String> _files = {};

  /// Reads the index of [language], so that the first text need not wait.
  static Future<void> prepare(String language) async =>
      _indexes[language] ??= await _load(language);

  /// The file with the recording of exactly this [text], or null.
  static Future<String?> recordingOf(String text, String language) async {
    if (!_indexes.containsKey(language)) await prepare(language);
    final name = _indexes[language]![text];
    if (name == null) return null;
    final key = '$language/$name';
    final known = _files[key];
    if (known != null) return known;
    final file = await _ask('file', language, {'name': '$name.ogg'});
    if (file != null) _files[key] = file;
    return file;
  }

  /// Gives tests the [indexes] by language.
  @visibleForTesting
  static void setForTest(Map<String, Map<String, String>> indexes) {
    _files.clear();
    _indexes
      ..clear()
      ..addAll(indexes);
  }

  static Future<Map<String, String>> _load(String language) async {
    final index = await _ask('index', language);
    return index == null
        ? const {}
        : (jsonDecode(index) as Map).cast<String, String>();
  }

  /// Null as well when there is nobody to ask, as in tests.
  static Future<String?> _ask(String method, String language,
      [Map<String, String> more = const {}]) async {
    try {
      return await channel
          .invokeMethod<String>(method, {'language': language, ...more});
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
