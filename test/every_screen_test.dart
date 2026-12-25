import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/coloring_page.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:animal_sounds_flutter/pages/daily_discovery_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/gallery_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/gear_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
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
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// Every page in every language, on a small phone, the same one turned, a
/// tablet and a turned tablet: nothing runs out of its box, nothing throws.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);

  const screens = [Size(360, 640), Size(640, 360), Size(800, 1280), Size(1280, 800)];
  // The longest name in most languages.
  final animal =
      AnimalRepository.animals.firstWhere((a) => a.name == 'african_wild_dog');

  final pages = <Widget Function()>[
    () => const MapPage(start: 5),
    () => const AnimalHomePage(AnimalHome.savanna),
    () => StagePage(animal: animal),
    () => AnimalInfoPage(animal: animal),
    () => ColoringPage(animal: animal),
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
    () => const CreditsPage(),
  ];

  Future<Set<String>> problemsOf(
    WidgetTester tester,
    Widget Function() page, {
    required List<String> languages,
    required List<Size> screens,
    required double systemBar,
  }) async {
    final problems = <String>{};
    for (final language in languages) {
      for (final screen in screens) {
        for (final adsRemoved in [true, false]) {
          await pumpPage(tester, page(),
              language: language,
              width: screen.width,
              height: screen.height,
              systemBar: systemBar,
              devicePixelRatio: 1,
              adsRemoved: adsRemoved);
          await scrollThrough(tester);
          for (Object? e = tester.takeException();
              e != null;
              e = tester.takeException()) {
            problems.add('$language ${screen.width.round()}x'
                '${screen.height.round()}: ${'$e'.split('\n').first}');
          }
        }
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    return problems;
  }

  for (final page in pages) {
    testWidgets('${page().runtimeType} holds on every screen', (tester) async {
      expect(
        await problemsOf(tester, page,
            languages: languages, screens: screens, systemBar: 48),
        isEmpty,
      );
    });

    // Android lets a window be as low as 220.
    testWidgets('${page().runtimeType} holds next to another app',
        (tester) async {
      expect(
        await problemsOf(tester, page,
            languages: ['de-DE'],
            screens: const [
              Size(360, 220), Size(360, 260), Size(360, 320), Size(411, 400), //
              Size(640, 220),
            ],
            systemBar: 0),
        isEmpty,
      );
    });
  }
}
