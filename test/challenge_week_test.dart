import 'dart:convert';

import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/models/challenge_week.dart';
import 'package:animal_sounds_flutter/models/weekly_challenge.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/sound_library.dart';
import 'package:animal_sounds_flutter/utils/icon_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Providers load from SharedPreferences in their constructors.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

/// A provider whose clock can be moved with [setNow].
class _Clock {
  _Clock(this.now);
  DateTime now;

  Future<ChallengeProvider> open() async {
    final provider = ChallengeProvider(clock: () => now);
    addTearDown(provider.dispose);
    await settle();
    return provider;
  }
}

List<String> ids(ChallengeProvider provider) =>
    [for (final challenge in provider.challenges) challenge.id];

/// Every template once, collected from many weeks.
Future<Map<String, WeeklyChallenge>> allChallenges() async {
  final found = <String, WeeklyChallenge>{};
  for (var week = 0; week < 60; week++) {
    SharedPreferences.setMockInitialValues({});
    final provider =
        await _Clock(DateTime(2026, 1, 5 + week * 7, 12)).open();
    for (final challenge in provider.challenges) {
      found[challenge.id.substring(0, challenge.id.lastIndexOf('_w'))] =
          challenge;
    }
  }
  return found;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => SoundLibrary.setForTest(null));

  group('five new animals', () {
    /// The first [found] animals are discovered already.
    Map<String, Object> knowing(int found) => {
          'animal_discoveries': jsonEncode({
            for (var id = 0; id < found; id++)
              '$id': {
                'animalId': id,
                'soundListened': true,
                'infoVisited': true,
                'discoveredAt': '2026-11-02T10:00:00.000',
              },
          }),
        };
    final all = AnimalRepository.animals.length;

    /// A week whose first three tasks hold this one.
    Future<DateTime> itsWeek() async {
      for (var week = 0; week < 60; week++) {
        final now = DateTime(2026, 1, 5 + week * 7, 12);
        SharedPreferences.setMockInitialValues({});
        if (ids(await _Clock(now).open()).any((id) => id.startsWith('discover_5'))) {
          return now;
        }
      }
      throw StateError('no such week');
    }

    test('are only asked for while there are five', () async {
      final now = await itsWeek();
      for (final (found, asked) in [
        (0, true), (all - 5, true), (all - 4, false), (all, false), //
      ]) {
        SharedPreferences.setMockInitialValues(knowing(found));
        final provider = await _Clock(now).open();
        expect(provider.challenges, hasLength(3), reason: '$found found');
        expect(ids(provider).any((id) => id.startsWith('discover_5')), asked,
            reason: '$found found');
        expect(ids(provider).toSet(), hasLength(3));
      }
    });

    test('nor when the week changes while the app is open', () async {
      final now = await itsWeek();
      SharedPreferences.setMockInitialValues(knowing(all));
      final clock = _Clock(now.subtract(const Duration(days: 7)));
      final provider = await clock.open();
      clock.now = now;
      provider.recordEvent('game', score: 1);
      await settle();
      expect(provider.challenges, hasLength(3));
      expect(ids(provider).any((id) => id.startsWith('discover_5')), isFalse);
    });
  });

  group('ChallengeWeek', () {
    test('a week runs from Monday to Sunday', () {
      final monday = ChallengeWeek.keyOf(DateTime(2026, 11, 16));
      expect(ChallengeWeek.keyOf(DateTime(2026, 11, 22, 23, 59)), monday);
      expect(ChallengeWeek.keyOf(DateTime(2026, 11, 23)), monday + 1);
      expect(ChallengeWeek.keyOf(DateTime(2026, 11, 15, 23, 59)), monday - 1);
    });

    test('New Year does not cut a week in two', () {
      final thursday = ChallengeWeek.keyOf(DateTime(2026, 12, 31));
      expect(ChallengeWeek.keyOf(DateTime(2027, 1, 1)), thursday);
      expect(ChallengeWeek.keyOf(DateTime(2027, 1, 3, 23)), thursday);
      expect(ChallengeWeek.keyOf(DateTime(2027, 1, 4)), thursday + 1);
    });

    test('the shown number is the calendar week', () {
      expect(ChallengeWeek.numberOf(DateTime(2026, 1, 1)), 1);
      expect(ChallengeWeek.numberOf(DateTime(2026, 12, 31)), 53);
      expect(ChallengeWeek.numberOf(DateTime(2027, 1, 3)), 53);
      expect(ChallengeWeek.numberOf(DateTime(2027, 1, 4)), 1);
    });

    test('the countdown ends when the next week starts', () {
      for (var hour = 0; hour < 24 * 15; hour += 5) {
        final now = DateTime(2026, 12, 24, hour, 30);
        final end = ChallengeWeek.endOf(now);
        expect(end.isAfter(now), isTrue);
        expect(ChallengeWeek.keyOf(end), ChallengeWeek.keyOf(now) + 1);
        expect(
          ChallengeWeek.keyOf(end.subtract(const Duration(minutes: 1))),
          ChallengeWeek.keyOf(now),
        );
      }
    });
  });

  group('new challenges', () {
    test('come on Monday, not over New Year', () async {
      final clock = _Clock(DateTime(2026, 12, 31, 18));
      final before = ids(await clock.open());

      clock.now = DateTime(2027, 1, 2, 9);
      expect(ids(await clock.open()), before);

      clock.now = DateTime(2027, 1, 4, 9);
      expect(ids(await clock.open()), isNot(before));
    });

    test('come when the app stayed in memory over Monday', () async {
      final clock = _Clock(DateTime(2026, 11, 22, 20));
      final provider = await clock.open();
      final before = ids(provider);

      clock.now = DateTime(2026, 11, 23, 8);
      provider.recordEvent('listen', animalId: 5);
      await settle();
      final after = ids(provider);
      expect(after, isNot(before));

      // The saved list belongs to the new week as well.
      expect(ids(await clock.open()), after);
    });

    test('come when the app returns to the screen after Monday', () async {
      final clock = _Clock(DateTime(2026, 11, 22, 20));
      final provider = await clock.open();
      final before = ids(provider);
      final binding = TestWidgetsFlutterBinding.instance;

      clock.now = DateTime(2026, 11, 23, 8);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle();

      expect(ids(provider), isNot(before));
    });
  });

  group('updating from the old week numbers', () {
    String saved(int progress) => jsonEncode([
          WeeklyChallenge(
            id: 'complete_quiz_3_w46',
            titleKey: 'challenge_complete_quiz_title',
            descriptionKey: 'challenge_complete_quiz_desc',
            type: 'quiz',
            target: 3,
            progress: progress,
            iconCodePoint: 1,
          ).toJson(),
        ]);

    // 18 November 2026 is day 321 of the year: old week 46.
    final wednesday = DateTime(2026, 11, 18, 12);

    test('keeps the finished challenges of the running week', () async {
      SharedPreferences.setMockInitialValues({
        'weekly_challenges': saved(3),
        'weekly_challenge_week': 46,
      });
      final clock = _Clock(wednesday);
      final provider = await clock.open();
      expect(ids(provider), ['complete_quiz_3_w46']);
      expect(provider.completedCount, 1);

      // Still there on Sunday, new ones on Monday.
      clock.now = DateTime(2026, 11, 22, 12);
      expect((await clock.open()).completedCount, 1);
      clock.now = DateTime(2026, 11, 23, 12);
      expect((await clock.open()).completedCount, 0);
    });

    test('drops challenges of an older week', () async {
      SharedPreferences.setMockInitialValues({
        'weekly_challenges': saved(3),
        'weekly_challenge_week': 45,
      });
      expect((await _Clock(wednesday).open()).completedCount, 0);
    });

    test('unreadable saved challenges are replaced', () async {
      SharedPreferences.setMockInitialValues({
        'weekly_challenges': 'not json',
        'weekly_challenge_week': 46,
      });
      expect((await _Clock(wednesday).open()).challenges, hasLength(3));
    });
  });

  test('every challenge shows its own icon', () async {
    final challenges = await allChallenges();
    expect(challenges, hasLength(16));

    final icons = {
      for (final challenge in challenges.values)
        challengeIconFromCodePoint(challenge.iconCodePoint),
    };
    expect(icons, hasLength(16));
    expect(icons, isNot(contains(Icons.help_outline_rounded)));
  });

  group('listen to all sea animals', () {
    final sea = {
      for (final animal in AnimalRepository.inGroup(AnimalGroup.water))
        if (animal.home != AnimalHome.lake) animal.name,
    };

    test('asks for every sea animal that has a sound', () async {
      SoundLibrary.setForTest({'lion', 'dolphin', 'whale', 'crocodile'});
      expect((await allChallenges())['listen_sea_all']!.target, 2);

      SoundLibrary.setForTest(null);
      expect((await allChallenges())['listen_sea_all']!.target, sea.length);
    });

    test('is finished only after the last one', () async {
      final names = ['dolphin', 'whale', 'seal', 'walrus'];
      SoundLibrary.setForTest({...names, 'crocodile'});
      final challenge = (await allChallenges())['listen_sea_all']!;
      final provider = await _Clock(DateTime(2026, 11, 18)).open();
      provider.setChallengesForTesting([challenge]);
      int id(String name) => AnimalRepository.animals
          .firstWhere((animal) => animal.name == name)
          .index;

      for (final name in ['crocodile', 'dolphin', 'dolphin', 'whale', 'seal']) {
        provider.recordEvent('listen', animalId: id(name));
      }
      expect(challenge.progress, 3);
      expect(challenge.isCompleted, isFalse);

      provider.recordEvent('listen', animalId: id('walrus'));
      expect(challenge.isCompleted, isTrue);
    });
  });
}
