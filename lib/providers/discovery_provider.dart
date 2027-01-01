import 'dart:convert';

import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/discovery.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DiscoveryProvider extends ChangeNotifier {
  static const String _storageKey = 'animal_discoveries';

  final Map<int, AnimalDiscovery> _discoveries = {};

  /// Callback invoked when an animal becomes fully discovered.
  /// Can be used by other systems (e.g. achievements) to react.
  void Function(int animalId)? onAnimalDiscovered;

  DiscoveryProvider() {
    _loadFromPrefs();
  }

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  int get totalAnimals => AnimalRepository.animals.length;

  int get discoveredCount =>
      _discoveries.values.where((d) => d.isDiscovered).length;

  /// Distinct animals whose sound has been played at least once.
  int get soundListenedCount =>
      _discoveries.values.where((d) => d.soundListened).length;

  /// Distinct animals whose info page has been opened at least once.
  int get infoVisitedCount =>
      _discoveries.values.where((d) => d.infoVisited).length;

  double get progressPercentage =>
      totalAnimals == 0 ? 0.0 : discoveredCount / totalAnimals;

  bool isDiscovered(int animalId) =>
      _discoveries[animalId]?.isDiscovered ?? false;

  /// Whether a child has met the animal: heard it or opened its page. A badge
  /// asks for both, see [isDiscovered].
  bool isFound(int animalId) => switch (_discoveries[animalId]) {
        null => false,
        final met =>
          met.soundListened || met.infoVisited || met.discoveredAt != null,
      };

  int foundOf(Iterable<Animal> animals) =>
      animals.where((animal) => isFound(animal.index)).length;

  AnimalDiscovery getDiscovery(int animalId) =>
      _discoveries[animalId] ??
      AnimalDiscovery(animalId: animalId);

  Map<int, AnimalDiscovery> get allDiscoveries =>
      Map.unmodifiable(_discoveries);

  // ---------------------------------------------------------------------------
  // Mutations
  // ---------------------------------------------------------------------------

  Future<void> markSoundListened(int animalId) async {
    final current = getDiscovery(animalId);
    if (current.soundListened) return;
    await _update(current, current.copyWith(soundListened: true));
  }

  Future<void> markInfoVisited(int animalId) async {
    final current = getDiscovery(animalId);
    if (current.infoVisited) return;
    await _update(current, current.copyWith(infoVisited: true));
  }

  Future<void> _update(AnimalDiscovery before, AnimalDiscovery after) async {
    final isNew = !before.isDiscovered && after.isDiscovered;
    _discoveries[after.animalId] = _dated(after);
    notifyListeners();
    if (isNew) onAnimalDiscovered?.call(after.animalId);
    await _saveToPrefs();
  }

  /// Gives a discovered animal its date, which makes the discovery permanent.
  AnimalDiscovery _dated(AnimalDiscovery discovery) =>
      discovery.isDiscovered && discovery.discoveredAt == null
          ? discovery.copyWith(discoveredAt: DateTime.now())
          : discovery;

  // ---------------------------------------------------------------------------
  // Persistence
  // ---------------------------------------------------------------------------

  /// How many animals were discovered when it was saved last; for whoever needs
  /// the number before a provider has loaded.
  static int savedCount(SharedPreferences? prefs) {
    final saved = prefs?.getString(_storageKey);
    if (saved == null) return 0;
    try {
      return (json.decode(saved) as Map<String, dynamic>)
          .values
          .where((entry) =>
              AnimalDiscovery.fromJson(entry as Map<String, dynamic>)
                  .isDiscovered)
          .length;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_storageKey);

    if (jsonString != null) {
      try {
        final Map<String, dynamic> jsonMap =
            json.decode(jsonString) as Map<String, dynamic>;

        var newlyDated = false;
        for (final entry in jsonMap.entries) {
          final saved = AnimalDiscovery.fromJson(
              entry.value as Map<String, dynamic>);
          final discovery = _dated(saved);
          newlyDated |= !identical(saved, discovery);
          _discoveries[discovery.animalId] = discovery;
        }
        notifyListeners();
        if (newlyDated) await _saveToPrefs();
      } catch (e) {
        debugPrint('DiscoveryProvider: failed to load discoveries: $e');
      }
    }
  }

  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> jsonMap = {};

    for (final entry in _discoveries.entries) {
      jsonMap[entry.key.toString()] = entry.value.toJson();
    }

    await prefs.setString(_storageKey, json.encode(jsonMap));
  }
}
