import 'dart:math';

import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/services/sound_player.dart';
import 'package:animal_sounds_flutter/services/sound_traits.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/animal.dart';
import '../repositories/animal_repository.dart';

class GameProvider with ChangeNotifier {
  static const String _highScoreKey = 'sound_guess_high_score';

  late final SoundPlayer _sound =
      SoundPlayer(onPlayingChanged: (_) => notifyListeners());
  final Random _random;

  int _highScore = 0;
  int _currentScore = 0;
  bool _isGameOver = false;
  bool _disposed = false;

  List<Animal> _currentOptions = [];
  Animal? _correctAnimal;
  Animal? _selectedAnimal;
  bool? _lastAnswerCorrect;

  int get highScore => _highScore;
  int get currentScore => _currentScore;
  bool get isGameOver => _isGameOver;
  bool get isPlaying => _sound.isPlaying;
  List<Animal> get currentOptions => _currentOptions;
  Animal? get correctAnimal => _correctAnimal;
  Animal? get selectedAnimal => _selectedAnimal;
  bool? get lastAnswerCorrect => _lastAnswerCorrect;

  GameProvider({Random? random}) : _random = random ?? Random() {
    _loadHighScore();
  }

  Future<void> _loadHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    _highScore = prefs.getInt(_highScoreKey) ?? 0;
    if (!_disposed) notifyListeners();
  }

  void startGame() {
    _currentScore = 0;
    _isGameOver = false;
    _selectedAnimal = null;
    _lastAnswerCorrect = null;
    pickNextRound();
    notifyListeners();
  }

  void pickNextRound() {
    _selectedAnimal = null;
    _lastAnswerCorrect = null;

    // Only an animal with a sound can be the one to guess; the wrong
    // choices may be any animal that does not sound like it.
    final question = _questionAnimals;
    final correct = question[_random.nextInt(question.length)];
    _correctAnimal = correct;

    final others = [
      for (final animal in AnimalRepository.animals)
        if (!soundAlike(animal.name, correct.name)) animal,
    ]..shuffle(_random);
    final wrongAnimals = others.take(3).toList();

    _currentOptions = [correct, ...wrongAnimals];
    _currentOptions.shuffle(_random);

    notifyListeners();
  }

  /// The animals that may be the question: those a child can guess by ear.
  ///
  /// With so few sounds in the app that none of them can be guessed, a hard
  /// question is still better than a crash.
  static List<Animal> get _questionAnimals {
    final audible = AnimalRepository.withSound;
    final guessable = [
      for (final animal in audible)
        if (!notGuessable.contains(animal.name)) animal,
    ];
    if (guessable.isNotEmpty) return guessable;
    return audible.isNotEmpty ? audible : AnimalRepository.animals;
  }

  Future<void> playSound() async {
    final animal = _correctAnimal;
    if (animal == null || !animal.hasSound) return;
    await _sound.play(animal.soundPath);
  }

  /// Silences the round's sound; the page calls this when it is left.
  Future<void> stopSound() => _sound.stop();

  /// Called when a Guess the Sound round ends; weekly challenges listen here.
  void Function(int score)? onGameOver;

  bool checkAnswer(int animalIndex) {
    if (_isGameOver || _correctAnimal == null) return false;

    final selectedOption = _currentOptions[animalIndex];
    _selectedAnimal = selectedOption;
    final isCorrect = selectedOption.index == _correctAnimal!.index;

    if (isCorrect) {
      _currentScore++;
      _lastAnswerCorrect = true;
    } else {
      _isGameOver = true;
      _lastAnswerCorrect = false;
      saveHighScore();
      onGameOver?.call(_currentScore);
      AnalyticsService().soundGameOver(_currentScore);
    }

    notifyListeners();
    return isCorrect;
  }

  Future<void> saveHighScore() async {
    if (_currentScore > _highScore) {
      _highScore = _currentScore;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_highScoreKey, _highScore);
      notifyListeners();
    }
  }

  bool get isNewHighScore => _currentScore > 0 && _currentScore >= _highScore;

  int get starRating {
    if (_currentScore >= 15) return 3;
    if (_currentScore >= 8) return 2;
    if (_currentScore >= 3) return 1;
    return 0;
  }

  @override
  void dispose() {
    _disposed = true;
    _sound.dispose();
    super.dispose();
  }
}
