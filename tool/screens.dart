import 'package:animal_sounds_flutter/map/planet_pictures.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/paw.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/pages/collection_page.dart';
import 'package:animal_sounds_flutter/pages/tabs/animals_tab.dart';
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
    'animals': () => const AnimalsTab(),
    'collection': () => const CollectionPage(),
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
        painted: [
          if (name.startsWith('map-'))
            for (final home in walk) ...PlanetPictures.of(home),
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
