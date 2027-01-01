import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/coloring_data.dart';
import '../repositories/animal_repository.dart';

/// Provider that manages saved paintings for the gallery feature.
class ColoringProvider extends ChangeNotifier {
  List<SavedPainting> _savedPaintings = [];
  bool _isLoaded = false;

  List<SavedPainting> get savedPaintings => _savedPaintings;
  bool get isLoaded => _isLoaded;

  @visibleForTesting
  void setPaintingsForTesting(List<SavedPainting> paintings) {
    _savedPaintings = paintings;
    _isLoaded = true;
    notifyListeners();
  }

  /// The names of the animals that have a painting in the gallery.
  Set<String> get paintedAnimals =>
      {for (final painting in _savedPaintings) painting.animalName};

  /// Called once per painting that was saved.
  VoidCallback? onPaintingSaved;

  /// Returns the app-specific directory used to store paintings.
  Future<Directory> _getPaintingsDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final paintingsDir = Directory('${appDir.path}/paintings');
    if (!await paintingsDir.exists()) {
      await paintingsDir.create(recursive: true);
    }
    return paintingsDir;
  }

  /// The ending of a file that is still being written.
  static const String _unfinished = '.part';

  /// Loads all saved paintings from the storage directory.
  Future<void> loadSavedPaintings() async {
    try {
      final dir = await _getPaintingsDirectory();
      final files = [
        for (final file in dir.listSync().whereType<File>())
          if (!file.path.endsWith(_unfinished)) file,
      ];

      // Sort by modification time, newest first.
      files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));

      _savedPaintings = files.map((file) {
        final fileName = file.uri.pathSegments.last;
        // File name format: painting_<animalName>_<timestamp>.png
        final parts = fileName.replaceAll('.png', '').split('_');
        String animalName = '';
        DateTime createdAt = file.statSync().modified;

        if (parts.length >= 3) {
          // Extract animal name (could be multi-word, join all middle parts).
          animalName =
              animalNameFrom(parts.sublist(1, parts.length - 1).join('_'));
          final timestamp = int.tryParse(parts.last);
          if (timestamp != null) {
            createdAt = DateTime.fromMillisecondsSinceEpoch(timestamp);
          }
        }

        return SavedPainting(
          filePath: file.path,
          animalName: animalName,
          createdAt: createdAt,
        );
      }).toList();

      _isLoaded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading saved paintings: $e');
      _savedPaintings = [];
      _isLoaded = true;
      notifyListeners();
    }
  }

  /// The animal behind the name part of a painting file.
  ///
  /// Versions up to 1.6.0 dropped the underscore when saving ("seaturtle" for
  /// "sea_turtle"), which left the label without a translation.
  @visibleForTesting
  static String animalNameFrom(String fileNamePart) {
    for (final animal in AnimalRepository.animals) {
      if (animal.name == fileNamePart ||
          animal.name.replaceAll('_', '') == fileNamePart) {
        return animal.name;
      }
    }
    return fileNamePart;
  }

  /// Saves a painting image to the app storage directory.
  ///
  /// Returns the file path of the saved image.
  Future<String?> savePainting(Uint8List imageData, String animalName) async {
    try {
      final dir = await _getPaintingsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final sanitizedName = animalName.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
      final fileName = 'painting_${sanitizedName}_$timestamp.png';
      final file = File('${dir.path}/$fileName');

      // Only a whole picture gets its name: a full phone or a closed app must
      // not leave half a one in the gallery.
      final part = File('${file.path}$_unfinished');
      try {
        await part.writeAsBytes(imageData, flush: true);
        await part.rename(file.path);
      } catch (_) {
        if (await part.exists()) await part.delete();
        rethrow;
      }

      _savedPaintings.insert(
        0,
        SavedPainting(
          filePath: file.path,
          animalName: animalName,
          createdAt: DateTime.fromMillisecondsSinceEpoch(timestamp),
        ),
      );

      onPaintingSaved?.call();
      notifyListeners();
      return file.path;
    } catch (e) {
      debugPrint('Error saving painting: $e');
      return null;
    }
  }

  /// Saves a painting that always looks the same, as the new colouring makes
  /// it, unless the gallery has just this one already.
  Future<void> keepOnce(Uint8List imageData, String animalName) async {
    if (!_isLoaded) await loadSavedPaintings();
    for (final painting in _savedPaintings) {
      if (painting.animalName != animalName) continue;
      final file = File(painting.filePath);
      if (await file.exists() && await file.length() == imageData.length) {
        return;
      }
    }
    await savePainting(imageData, animalName);
  }

  /// Deletes a painting from storage and removes it from the list.
  Future<bool> deletePainting(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
      _savedPaintings.removeWhere((p) => p.filePath == path);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting painting: $e');
      return false;
    }
  }
}
