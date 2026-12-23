import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/animal_sound_page.dart';
import 'package:animal_sounds_flutter/pages/daily_discovery_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// The pages about one animal, which speak and play.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);

  // A long name in most languages, and a sound that is not a voice.
  final beetle =
      AnimalRepository.animals.firstWhere((a) => a.name == 'stag_beetle');

  testFits('the information', () => AnimalInfoPage(animal: beetle));
  testFits('the sound', () => AnimalSoundPage(animal: beetle));
  testFits('the animal of the day', () => const DailyDiscoveryPage());
  testFits('the achievements', () => const AchievementsPage());
  testFits('the start of the quiz', () => const QuizStartPage());
}
