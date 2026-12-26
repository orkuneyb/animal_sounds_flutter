import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The recorded voice: which texts it has read, and where.
///
/// `assets/voice/<language>/index.json` names a recording for each text, by the
/// text itself. A text that was changed after its recording is therefore not
/// found, and nobody hears words that no longer stand on the screen. The files
/// are made with `tool/voice`; `test/voices_test.dart` says which are missing.
class Voices {
  Voices._();

  static final Map<String, Map<String, String>> _indexes = {};

  /// Reads the index of [language], so that the first text need not wait.
  static Future<void> prepare(String language) async =>
      _indexes[language] ??= await _load(language);

  /// The recording of exactly this [text], or null.
  static Future<String?> recordingOf(String text, String language) async {
    if (!_indexes.containsKey(language)) await prepare(language);
    final file = _indexes[language]![text];
    return file == null ? null : 'assets/voice/$language/$file.ogg';
  }

  /// Gives tests the [indexes] by language: files take real time to read,
  /// which their clock does not have.
  @visibleForTesting
  static void setForTest(Map<String, Map<String, String>> indexes) => _indexes
    ..clear()
    ..addAll(indexes);

  static Future<Map<String, String>> _load(String language) async {
    try {
      // Not loadString: it hands a large file to another isolate.
      final bytes =
          await rootBundle.load('assets/voice/$language/index.json');
      final index =
          jsonDecode(utf8.decode(Uint8List.sublistView(bytes))) as Map;
      return index.cast<String, String>();
    } catch (_) {
      // A language without recordings.
      return const {};
    }
  }
}
