import 'package:animal_sounds_flutter/map/planet_pictures.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/paw.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/gear_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens_kit.dart';

/// Every screen of 2.0 in one language. See screens_kit.dart.
/// The language comes from the command line:
///
///     flutter test tool/screens.dart --dart-define=language=ar-SA
void main() {
  const language = String.fromEnvironment('language', defaultValue: 'tr-TR');
  setUpAll(() => loadScreenFonts(language));

  Animal named(String name) =>
      AnimalRepository.animals.firstWhere((animal) => animal.name == name);
  final pages = <String, Widget Function()>{
    // A light home, a dark one, and the longest name.
    'map-house': () => const MapPage(),
    'map-jungle': () => const MapPage(start: 6),
    'map-ice': () => const MapPage(start: 11),
    // Some found and some hiding, on land, on snow and under water.
    'home-meadow': () => const AnimalHomePage(AnimalHome.meadow, start: 2),
    'home-savanna': () => const AnimalHomePage(AnimalHome.savanna, start: 1),
    'home-ice': () => const AnimalHomePage(AnimalHome.ice),
    'home-shore': () => const AnimalHomePage(AnimalHome.sea),
    'home-deep': () => const AnimalHomePage(AnimalHome.sea, start: 1),
    // A page with gaps and one in the middle of the walk.
    'album-house': () => const AlbumPage(),
    'album-savanna': () => const AlbumPage(start: 7),
    'today': () => const TodayPage(),
    'games': () => const GamesPage(),
    'animals': () => const AnimalListPage(),
    'gear': () => const GearPage(),
    // On the ground, under water and on a branch.
    'stage-lion': () => StagePage(animal: named('lion')),
    'stage-shark': () => StagePage(animal: named('shark')),
    'stage-owl': () => StagePage(animal: named('owl')),
    'wood': () => const _Wood(),
  };
  for (final MapEntry(key: name, value: page) in pages.entries) {
    testWidgets(name, (tester) async {
      await takeScreen(
        tester,
        name,
        page(),
        language: language,
        // Until those that were found have come out, one after the other.
        then: () async {
          for (var i = 0; name.startsWith('home-') && i < 60; i++) {
            await tester.pump(const Duration(milliseconds: 50));
          }
        },
        painted: [
          if (name.startsWith('map-'))
            for (final home in walk) ...PlanetPictures.of(home),
          if (name.startsWith('home-'))
            for (final stop in stopsOf((page() as AnimalHomePage).home)) ...[
              stop.scene.picture,
              stop.scene.hides,
              for (final animal in stop.animals) animal.imagePath,
            ],
        ],
      );
    });
  }
}

/// The wooden parts next to each other.
class _Wood extends StatelessWidget {
  const _Wood();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFA8D94E),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final home in AnimalHome.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Center(
                  child: PlankSign(home.labelKey.tr(),
                      size: 28, seed: home.index),
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final icon in [
                  Icons.home_rounded,
                  Icons.favorite_rounded,
                  Icons.mic_rounded,
                ])
                  LogButton(size: 56, icon: icon, label: '', onTap: () {}),
                const CustomPaint(
                  size: Size(90, 84),
                  painter: PawPainter(Tones.paw, edge: Tones.pawDark),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final end in PlankEnd.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Plank(
                  point: end,
                  seed: end.index + 5,
                  child: Text('lion'.tr(), style: carvedText(22)),
                ),
              ),
          ],
        ),
      );
}
