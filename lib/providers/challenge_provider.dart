import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/animal_traits.dart';
import '../models/challenge_week.dart';
import '../models/weekly_challenge.dart';
import '../repositories/animal_repository.dart';
import 'discovery_provider.dart';

class ChallengeProvider with ChangeNotifier {
  static const String _challengesKey = 'weekly_challenges';
  static const String _weekKey = 'weekly_challenge_week_key';

  /// Written by versions up to 1.6.0, see [ChallengeWeek.legacyNumberOf].
  static const String _legacyWeekNumberKey = 'weekly_challenge_week';

  final DateTime Function() _now;
  late final AppLifecycleListener _lifecycle;

  SharedPreferences? _prefs;
  List<WeeklyChallenge> _challenges = [];

  /// The week [_challenges] belong to; null until they are loaded.
  int? _challengesWeek;

  List<WeeklyChallenge> get challenges => _challenges;

  @visibleForTesting
  void setChallengesForTesting(List<WeeklyChallenge> challenges) =>
      _challenges = challenges;

  int get completedCount => _challenges.where((c) => c.isCompleted).length;
  int get totalCount => _challenges.length;
  String get weeklyProgress => '$completedCount/$totalCount';
  bool get allCompleted =>
      _challenges.isNotEmpty && _challenges.every((c) => c.isCompleted);

  /// The calendar week shown on the challenge screen.
  int get currentWeekNumber => ChallengeWeek.numberOf(_now());

  Duration get timeRemaining {
    final now = _now();
    return ChallengeWeek.endOf(now).difference(now);
  }

  int get daysRemaining => timeRemaining.inDays;

  /// [clock] replaces the device clock in tests.
  ChallengeProvider({DateTime Function()? clock})
      : _now = clock ?? DateTime.now {
    _loadChallenges();
    _lifecycle = AppLifecycleListener(onResume: _startNewWeekIfDue);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _loadChallenges() async {
    final prefs = _prefs = await SharedPreferences.getInstance();
    final now = _now();
    final week = ChallengeWeek.keyOf(now);
    final savedWeek = prefs.getInt(_weekKey);
    // After the update from the old week numbers, the running challenges stay
    // until Monday so that nobody loses a finished one.
    final isSavedForNow = savedWeek != null
        ? savedWeek == week
        : prefs.getInt(_legacyWeekNumberKey) ==
            ChallengeWeek.legacyNumberOf(now);

    // Load stored challenges, or generate new ones in a new week
    final stored =
        isSavedForNow ? _decode(prefs.getString(_challengesKey)) : null;
    _challenges = stored ?? _generateChallenges(week);
    _challengesWeek = week;
    if (stored == null || savedWeek == null) await _saveChallenges();
    notifyListeners();
  }

  /// The saved challenges, or null when there are none or they are unreadable.
  List<WeeklyChallenge>? _decode(String? stored) {
    if (stored == null) return null;
    try {
      final templates = {for (final t in _getChallengeTemplates()) t['id']: t};
      return (jsonDecode(stored) as List<dynamic>).map((e) {
        final saved = WeeklyChallenge.fromJson(e as Map<String, dynamic>);
        final template = templates[_templateId(saved)];
        return template == null ? saved : _updated(saved, template);
      }).toList();
    } catch (e) {
      debugPrint('ChallengeProvider: failed to load challenges: $e');
      return null;
    }
  }

  /// [saved] with the icon and target of this app version. A finished
  /// challenge keeps its target, so it stays finished.
  WeeklyChallenge _updated(
      WeeklyChallenge saved, Map<String, dynamic> template) {
    return WeeklyChallenge(
      id: saved.id,
      titleKey: saved.titleKey,
      descriptionKey: saved.descriptionKey,
      type: saved.type,
      target: saved.isCompleted ? saved.target : template['target'] as int,
      progress: saved.progress,
      iconCodePoint: template['iconCodePoint'] as int,
      seenAnimals: saved.seenAnimals,
    );
  }

  /// Replaces the challenges when a new week began while the app stayed in
  /// memory.
  void _startNewWeekIfDue() {
    final week = ChallengeWeek.keyOf(_now());
    if (_challengesWeek == null || _challengesWeek == week) return;
    _challenges = _generateChallenges(week);
    _challengesWeek = week;
    _saveChallenges();
    notifyListeners();
  }

  /// The template a challenge was made from: its id without the week.
  static String _templateId(WeeklyChallenge challenge) {
    final cut = challenge.id.lastIndexOf('_w');
    return cut == -1 ? challenge.id : challenge.id.substring(0, cut);
  }

  List<WeeklyChallenge> _generateChallenges(int week) {
    final templates = _getChallengeTemplates();
    final random = Random(week * 1337);

    final shuffled = List<Map<String, dynamic>>.from(templates);
    shuffled.shuffle(random);

    // Whoever knows nearly all animals could never find five new ones.
    final left = AnimalRepository.animals.length -
        DiscoveryProvider.savedCount(_prefs);
    final possible =
        shuffled.where((t) => t['type'] != 'discover' || t['target'] <= left);

    return possible.take(3).map((t) {
      return WeeklyChallenge(
        id: '${t['id']}_w$week',
        titleKey: t['titleKey'] as String,
        descriptionKey: t['descriptionKey'] as String,
        type: t['type'] as String,
        target: t['target'] as int,
        progress: 0,
        iconCodePoint: t['iconCodePoint'] as int,
      );
    }).toList();
  }

  List<Map<String, dynamic>> _getChallengeTemplates() {
    return [
      {
        'id': 'listen_farm_5',
        'titleKey': 'challenge_listen_farm_title',
        'descriptionKey': 'challenge_listen_farm_desc',
        'type': 'listen',
        'target': 5,
        'iconCodePoint': Icons.headphones_rounded.codePoint,
      },
      {
        'id': 'complete_quiz_3',
        'titleKey': 'challenge_complete_quiz_title',
        'descriptionKey': 'challenge_complete_quiz_desc',
        'type': 'quiz',
        'target': 3,
        'iconCodePoint': Icons.quiz_rounded.codePoint,
      },
      {
        'id': 'perfect_quiz',
        'titleKey': 'challenge_perfect_quiz_title',
        'descriptionKey': 'challenge_perfect_quiz_desc',
        'type': 'quiz',
        'target': 1,
        'iconCodePoint': Icons.star_rounded.codePoint,
      },
      {
        'id': 'visit_info_wild_5',
        'titleKey': 'challenge_visit_info_wild_title',
        'descriptionKey': 'challenge_visit_info_wild_desc',
        'type': 'info',
        'target': 5,
        'iconCodePoint': Icons.info_rounded.codePoint,
      },
      {
        'id': 'add_fav_3',
        'titleKey': 'challenge_add_fav_title',
        'descriptionKey': 'challenge_add_fav_desc',
        'type': 'favorite',
        'target': 3,
        'iconCodePoint': Icons.favorite_rounded.codePoint,
      },
      {
        'id': 'listen_10_diff',
        'titleKey': 'challenge_listen_10_diff_title',
        'descriptionKey': 'challenge_listen_10_diff_desc',
        'type': 'listen',
        'target': 10,
        'iconCodePoint': Icons.music_note_rounded.codePoint,
      },
      {
        'id': 'discover_5_new',
        'titleKey': 'challenge_discover_5_title',
        'descriptionKey': 'challenge_discover_5_desc',
        'type': 'discover',
        'target': 5,
        'iconCodePoint': Icons.explore_rounded.codePoint,
      },
      {
        'id': 'play_game_3',
        'titleKey': 'challenge_play_game_title',
        'descriptionKey': 'challenge_play_game_desc',
        'type': 'game',
        'target': 3,
        'iconCodePoint': Icons.gamepad_rounded.codePoint,
      },
      {
        'id': 'read_facts_5',
        'titleKey': 'challenge_read_facts_title',
        'descriptionKey': 'challenge_read_facts_desc',
        'type': 'info',
        'target': 5,
        'iconCodePoint': Icons.auto_stories_rounded.codePoint,
      },
      {
        'id': 'listen_sea_all',
        'titleKey': 'challenge_listen_sea_title',
        'descriptionKey': 'challenge_listen_sea_desc',
        'type': 'listen',
        // Only animals that can be heard; grows as sounds are added.
        'target': max(
          1,
          AnimalRepository.withSound
              .where((animal) => _seaAnimals.contains(animal.index))
              .length,
        ),
        'iconCodePoint': Icons.waves_rounded.codePoint,
      },
      {
        'id': 'quiz_no_hint',
        'titleKey': 'challenge_quiz_no_hint_title',
        'descriptionKey': 'challenge_quiz_no_hint_desc',
        'type': 'quiz',
        'target': 1,
        'iconCodePoint': Icons.psychology_rounded.codePoint,
      },
      {
        'id': 'visit_info_8',
        'titleKey': 'challenge_visit_info_8_title',
        'descriptionKey': 'challenge_visit_info_8_desc',
        'type': 'info',
        'target': 8,
        'iconCodePoint': Icons.menu_book_rounded.codePoint,
      },
      {
        'id': 'listen_15_total',
        'titleKey': 'challenge_listen_15_title',
        'descriptionKey': 'challenge_listen_15_desc',
        'type': 'listen',
        'target': 15,
        'iconCodePoint': Icons.volume_up_rounded.codePoint,
      },
      {
        'id': 'fav_bird',
        'titleKey': 'challenge_fav_bird_title',
        'descriptionKey': 'challenge_fav_bird_desc',
        'type': 'favorite',
        'target': 1,
        'iconCodePoint': Icons.flutter_dash_rounded.codePoint,
      },
      {
        'id': 'quiz_good_2',
        'titleKey': 'challenge_quiz_good_title',
        'descriptionKey': 'challenge_quiz_good_desc',
        'type': 'quiz',
        'target': 2,
        'iconCodePoint': Icons.emoji_events_rounded.codePoint,
      },
      {
        'id': 'game_score_10',
        'titleKey': 'challenge_game_score_10_title',
        'descriptionKey': 'challenge_game_score_10_desc',
        'type': 'game',
        'target': 1,
        'iconCodePoint': Icons.leaderboard_rounded.codePoint,
      },
    ];
  }

  // Animal indexes per group, from the one animal list.
  static final Set<int> _farmAnimals =
      AnimalRepository.indexesIn(AnimalGroup.farm);

  /// The water group without the animals of lakes and rivers.
  static final Set<int> _seaAnimals = {
    for (final animal in AnimalRepository.inGroup(AnimalGroup.water))
      if (animal.home != AnimalHome.lake) animal.index,
  };
  static final Set<int> _wildAnimals =
      AnimalRepository.indexesIn(AnimalGroup.wild);
  static final Set<int> _birds = AnimalRepository.indexesIn(AnimalGroup.birds);

  /// Reports something the child did. Each active challenge advances only if
  /// the event meets what its description promises.
  ///
  /// [type] is one of `listen`, `info`, `favorite`, `discover`, `quiz`,
  /// `game`. [animalId] is needed for listen, info and favorite; [correct],
  /// [total] and [usedHint] for quiz; [score] for game.
  void recordEvent(
    String type, {
    int? animalId,
    int? correct,
    int? total,
    bool usedHint = false,
    int? score,
  }) {
    _startNewWeekIfDue();
    bool changed = false;
    for (final challenge in _challenges) {
      if (challenge.isCompleted) continue;
      if (_advances(_templateId(challenge), challenge, type,
          animalId: animalId,
          correct: correct,
          total: total,
          usedHint: usedHint,
          score: score)) {
        challenge.progress++;
        changed = true;
      }
    }
    if (changed) {
      _saveChallenges();
      notifyListeners();
    }
  }

  bool _advances(
    String template,
    WeeklyChallenge challenge,
    String type, {
    int? animalId,
    int? correct,
    int? total,
    required bool usedHint,
    int? score,
  }) {
    // Counts an animal once per challenge, optionally only from one group.
    bool newAnimal([Set<int>? group]) {
      if (animalId == null) return false;
      if (group != null && !group.contains(animalId)) return false;
      return challenge.seenAnimals.add(animalId);
    }

    switch (template) {
      case 'listen_farm_5':
        return type == 'listen' && newAnimal(_farmAnimals);
      case 'listen_sea_all':
        return type == 'listen' && newAnimal(_seaAnimals);
      case 'listen_10_diff':
        return type == 'listen' && newAnimal();
      case 'listen_15_total':
        return type == 'listen';
      case 'visit_info_wild_5':
        return type == 'info' && newAnimal(_wildAnimals);
      case 'read_facts_5':
        return type == 'info' && newAnimal();
      case 'visit_info_8':
        return type == 'info';
      case 'add_fav_3':
        return type == 'favorite' && newAnimal();
      case 'fav_bird':
        return type == 'favorite' && newAnimal(_birds);
      case 'discover_5_new':
        return type == 'discover';
      case 'complete_quiz_3':
        return type == 'quiz';
      case 'perfect_quiz':
        return type == 'quiz' && total != null && total > 0 && correct == total;
      case 'quiz_no_hint':
        return type == 'quiz' && !usedHint;
      case 'quiz_good_2':
        return type == 'quiz' && (correct ?? 0) >= 4;
      case 'play_game_3':
        return type == 'game';
      case 'game_score_10':
        return type == 'game' && (score ?? 0) >= 10;
    }
    return false;
  }

  Future<void> _saveChallenges() async {
    // The list is saved with its own week, which may already be over.
    final week = _challengesWeek;
    final encoded =
        jsonEncode(_challenges.map((c) => c.toJson()).toList());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_challengesKey, encoded);
    if (week != null) await prefs.setInt(_weekKey, week);
  }

  Future<void> refresh() async {
    await _loadChallenges();
  }
}
