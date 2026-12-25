import 'dart:convert';
import 'dart:math';

import 'package:animal_sounds_flutter/map/planet_pictures.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../tool/screens_kit.dart';

/// Photographs the pages that Google Play shows, in one language:
///
///     flutter test scripts/store_assets/capture_test.dart \
///         --dart-define=SHOT_LOCALE=de-DE --dart-define=SHOT_TABLET=true
///
/// The pictures land in build/store_assets/raw/<language>, those of a tablet
/// in raw-tablet. compose.py puts them into frames. SHOT_ONLY=01_map takes
/// just one. Needs no phone; the pages show the real app.
const _language = String.fromEnvironment('SHOT_LOCALE', defaultValue: 'en-US');
const _only = String.fromEnvironment('SHOT_ONLY');
const _tablet = bool.fromEnvironment('SHOT_TABLET');

/// A day whose animal is the flamingo, so that every run looks the same.
final _day = DateTime(2026, 12, 5, 10);

Animal _named(String name) =>
    AnimalRepository.animals.firstWhere((animal) => animal.name == name);

/// A child that plays for some weeks: much is found, something still hides.
Map<String, Object> _saved() {
  String key(DateTime day) => '${day.year}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
  final animals = AnimalRepository.animals;
  final found = [
    for (var id = 0; id < animals.length; id++)
      if (id % 4 != 3 || animals[id].name == 'lion') id,
  ];
  return {
    'reminder_offer_shown': true,
    'sound_guess_high_score': 12,
    'animal_discoveries': jsonEncode({
      for (final id in found)
        '$id': {'animalId': id, 'soundListened': true, 'infoVisited': true},
    }),
    'favorites': jsonEncode([
      for (final id in const [0, 14, 21])
        {'animalId': id, 'addedDate': _day.toIso8601String()},
    ]),
    'daily_streak_data': jsonEncode({
      'currentStreak': 5,
      'longestStreak': 5,
      'totalDays': 5,
      'lastVisitDate':
          _day.subtract(const Duration(days: 1)).toIso8601String(),
      'todayCompleted': false,
    }),
    'daily_completed_days': jsonEncode([
      for (var i = 1; i <= 5; i++) key(_day.subtract(Duration(days: i))),
    ]),
  };
}

void main() {
  setUpAll(() => loadScreenFonts(_language));

  void shot(
    String name,
    Widget Function() page, {
    Iterable<String> Function()? painted,
    Future<void> Function(WidgetTester tester)? then,
  }) {
    if (_only.isNotEmpty && _only != name) return;
    testWidgets(name, (tester) async {
      await takeScreen(
        tester,
        name,
        page(),
        language: _language,
        width: _tablet ? 800 : 1080 / 2.75,
        height: _tablet ? 1280 : 2340 / 2.75,
        pixelRatio: _tablet ? 2 : 2.75,
        top: 28,
        saved: _saved(),
        clock: () => _day,
        painted: painted?.call() ?? const [],
        then: () async => then?.call(tester),
        file: 'build/store_assets/raw${_tablet ? '-tablet' : ''}'
            '/$_language/$name.png',
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
  }

  shot('01_map', () => const MapPage(start: 7),
      painted: () => [for (final home in walk) ...PlanetPictures.of(home)]);
  shot('02_stage', () => StagePage(animal: _named('lion')));
  shot(
    '03_home',
    () => const AnimalHomePage(AnimalHome.farm),
    painted: () => [
      for (final stop in stopsOf(AnimalHome.farm)) ...[
        stop.scene.picture,
        stop.scene.hides,
        for (final animal in stop.animals) animal.imagePath,
      ],
    ],
    // Until those that were found have come out, one after the other.
    then: (tester) async {
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    },
  );
  shot('04_album', () => const AlbumPage(start: 7));
  shot(
    '05_guess',
    () => ChangeNotifierProvider(
      create: (_) => GameProvider(random: Random(5)),
      child: const SoundGuessGamePage(),
    ),
    then: (tester) => tester.pump(const Duration(seconds: 1)),
  );
  shot('06_today', () => const TodayPage(), then: (tester) async {
    // Some of the tasks of the week are under way.
    final week =
        tester.element(find.byType(TodayPage)).read<ChallengeProvider>();
    for (var i = 0; i < 3; i++) {
      week
        ..recordEvent('listen', animalId: i)
        ..recordEvent('info', animalId: i)
        ..recordEvent('discover', animalId: i);
    }
    week.recordEvent('quiz', correct: 5, total: 5);
    await tester.pump(const Duration(seconds: 1));
  });
  shot('07_info', () => AnimalInfoPage(animal: _named('lion')));
  shot('08_games', () => const GamesPage());
}
