import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Where the sounds lie that were unpacked to be played.
///
/// audioplayers unpacks them into a folder with a new name at every start of
/// the app and never deletes one, so the app grew on the phone day by day.
abstract final class SoundCache {
  static const String _folder = 'sounds';

  /// The names audioplayers gives by itself.
  static final RegExp _old = RegExp(
      r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$');

  /// One folder for every start. To be called before the first sound.
  static void install() => AudioCache.instance = AudioCache(cacheId: _folder);

  /// Deletes the folders that earlier starts left behind. Never throws.
  static Future<void> sweep() async {
    try {
      final temp = await getTemporaryDirectory();
      await for (final entry in temp.list()) {
        final name = entry.uri.pathSegments.lastWhere((part) => part.isNotEmpty,
            orElse: () => '');
        if (entry is Directory &&
            _old.hasMatch(name) &&
            await Directory('${entry.path}/animal_sounds').exists()) {
          await entry.delete(recursive: true);
        }
      }
    } catch (error) {
      debugPrint('Old sounds could not be deleted: $error');
    }
  }
}
