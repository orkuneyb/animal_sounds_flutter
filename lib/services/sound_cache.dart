import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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

  /// What to play for [asset], given without the leading `assets/`: its file,
  /// or its bytes on a phone that has no room for the file.
  static Future<Source> source(String asset) async {
    try {
      await unpack(asset);
      return AssetSource(asset);
    } on FileSystemException catch (error) {
      debugPrint('No file for a sound, it plays from memory: $error');
      final bytes = await rootBundle.load('assets/$asset');
      return BytesSource(Uint8List.sublistView(bytes), mimeType: 'audio/mpeg');
    }
  }

  /// Has the file of [asset] ready. One that is there already costs nothing.
  ///
  /// When room runs out Android deletes such files while the app runs.
  /// audioplayers goes on sending the phone there and learns only after 30
  /// seconds that nothing plays, so the file is looked for beforehand.
  static Future<void> unpack(String asset) async {
    final cache = AudioCache.instance;
    final file = cache.loadedFiles[asset];
    if (file != null && !File.fromUri(file).existsSync()) {
      cache.loadedFiles.remove(asset);
    }
    await cache.load(asset);
  }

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
