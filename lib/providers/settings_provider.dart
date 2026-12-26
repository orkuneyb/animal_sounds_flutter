import 'package:animal_sounds_flutter/utils/shared_preferences/sp_manager.dart';
import 'package:flutter/material.dart';

class SettingsProvider extends ChangeNotifier {
  double _animalSoundLevel = 0.0;

  SettingsProvider() {
    _initSoundLevel();
  }

  Future<void> _initSoundLevel() async {
    _animalSoundLevel = await SPManager.getAnimalSoundLevel();
    _readNames = await SPManager.getReadNames();
    notifyListeners();
  }

  bool _readNames = true;

  /// Whether the name of an animal is said after its sound.
  bool get readNames => _readNames;

  set readNames(bool value) {
    _readNames = value;
    SPManager.setReadNames(value);
    notifyListeners();
  }

  double get getAnimalSoundLevel => _animalSoundLevel;

  set setAnimalSoundLevel(double value) {
    _animalSoundLevel = value;
    SPManager.setAnimalSoundLevel(_animalSoundLevel);
    notifyListeners();
  }
}
