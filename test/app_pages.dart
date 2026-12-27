import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/animals_page.dart';
import 'package:animal_sounds_flutter/pages/coloring_page.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:animal_sounds_flutter/pages/daily_discovery_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/front_page.dart';
import 'package:animal_sounds_flutter/pages/gallery_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/gear_page.dart';
import 'package:animal_sounds_flutter/pages/language_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/paint_choice_page.dart';
import 'package:animal_sounds_flutter/pages/paint_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/pages/remove_ads_page.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/pages/weekly_challenge_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:flutter/widgets.dart';

/// An animal whose name is the longest in most languages.
final longNamed =
    AnimalRepository.animals.firstWhere((a) => a.name == 'african_wild_dog');

/// Every page of the app. A new page belongs in here: the tests that look at
/// all of them take it from this list.
final appPages = <Widget Function()>[
  () => const FrontPage(),
  () => const AnimalsPage(),
  () => const PaintChoicePage(),
  () => PaintPage(animal: longNamed),
  () => const MapPage(start: 5),
  () => const AnimalHomePage(AnimalHome.savanna),
  () => StagePage(animal: longNamed),
  () => AnimalInfoPage(animal: longNamed),
  () => ColoringPage(animal: longNamed),
  () => const AnimalListPage(),
  () => const TodayPage(),
  () => const DailyDiscoveryPage(),
  () => const WeeklyChallengePage(),
  () => const GamesPage(),
  () => const QuizStartPage(),
  () => const QuizPage(),
  () => const SoundGuessGamePage(),
  () => const ComparePage(),
  () => const AlbumPage(start: 7),
  () => const FavoritesPage(),
  () => const GalleryPage(),
  () => const AchievementsPage(),
  () => const GearPage(),
  () => const RemoveAdsPage(),
  () => const ParentDashboardPage(),
  () => const SettingsPage(),
  () => const LanguagePage(),
  () => const CreditsPage(),
];
