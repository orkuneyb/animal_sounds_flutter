import 'package:animal_sounds_flutter/map/planet_pictures.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/system_bar_harness.dart';
import 'screens_kit.dart';

/// Every page that has a banner, with the banner in its place, on a small
/// phone, a tall one and a tablet. See screens_kit.dart:
///
///     flutter test tool/screens_ads.dart --dart-define=language=de-DE
void main() {
  const language = String.fromEnvironment('language', defaultValue: 'tr-TR');
  const screens = {
    'small': Size(360, 640),
    'tall': Size(411, 915),
    'tablet': Size(800, 1280),
  };
  final pages = <String, Widget Function()>{
    'map': () => const MapPage(),
    'home': () => const AnimalHomePage(AnimalHome.savanna),
    'album': () => const AlbumPage(start: 7),
    'today': () => const TodayPage(),
    'games': () => const GamesPage(),
    'animals': () => const AnimalListPage(),
    'info': () => AnimalInfoPage(animal: AnimalRepository.animals.first),
    'favorites': () => const FavoritesPage(),
    'quiz': () => const QuizStartPage(),
  };

  setUpAll(() => loadScreenFonts(language));
  // ignore: invalid_use_of_visible_for_testing_member
  tearDown(() => AdService().resetEntitlementForTesting());

  for (final MapEntry(key: size, value: screen) in screens.entries) {
    for (final MapEntry(key: name, value: page) in pages.entries) {
      testWidgets('$name on a $size screen', (tester) async {
        installBanners();
        await takeScreen(
          tester,
          '$name-$size',
          page(),
          language: language,
          width: screen.width,
          height: screen.height,
          pixelRatio: size == 'tablet' ? 1 : 2,
          top: 24,
          ads: true,
          file: 'build/screens-ads/$language/$name-$size.png',
          then: () async {
            for (var i = 0; name == 'home' && i < 60; i++) {
              await tester.pump(const Duration(milliseconds: 50));
            }
          },
          painted: [
            if (name == 'map')
              for (final home in walk) ...PlanetPictures.of(home),
            if (name == 'home')
              for (final stop in stopsOf(AnimalHome.savanna)) ...[
                stop.scene.picture,
                stop.scene.hides,
                for (final animal in stop.animals) animal.imagePath,
              ],
          ],
        );
      });
    }
  }
}
