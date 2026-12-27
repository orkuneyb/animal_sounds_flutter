import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/daily_discovery_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/repositories/quiz_repository.dart';
import 'package:animal_sounds_flutter/services/name_reader.dart';
import 'package:animal_sounds_flutter/services/voices.dart';
import 'package:animal_sounds_flutter/stage/stage_parts.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'quiz_harness.dart';

/// The languages with a recorded voice, by the code of their locale.
const recorded = {
  'tr': 'tr-TR', 'en': 'en-US', 'es': 'es-ES', 'de': 'de-DE', //
  'pt': 'pt-BR', 'ru': 'ru-RU', 'hi': 'hi-IN', 'ar': 'ar-SA',
};

/// Every text the app reads aloud. Asked for on a page in the language that is
/// meant.
Set<String> spokenTexts() => {
      for (final animal in AnimalRepository.animals) ...[
        animal.name.tr(),
        for (final fact in animal.funFacts) fact.tr(),
        // The rows below "More".
        for (final row in [
          animal.description, animal.size, animal.weight, //
          animal.lifespan, animal.habitat, animal.diet,
        ])
          row.tr(),
      ],
      for (final home in AnimalHome.values)
        '${'info_lives'.tr()}: ${home.labelKey.tr()}',
      for (final food in AnimalFood.values)
        '${'info_eats'.tr()}: ${food.labelKey.tr()}',
      for (final size in AnimalSize.values)
        '${'info_size'.tr()}: ${size.labelKey.tr()}',
      for (final question in QuizRepository.allQuestions()) ...[
        question.question,
        ...question.options,
      ],
      for (final key in [
        'achievement_great_job', 'game_compare_desc', 'movement_sound', //
        'quiz_completed', 'quiz_description', 'sound_coming_soon',
        'sound_guess_description',
      ])
        key.tr(),
      // The end of a quiz, with every number it can have.
      for (var right = 0; right <= 5; right++) ...[
        'result_correct_answers'
            .tr(namedArgs: {'count': '$right', 'total': '5'}),
        'result_success_rate'.tr(namedArgs: {'percent': '${right * 20}'}),
      ],
    };

void main() {
  setUpAll(loadAppFonts);

  for (final MapEntry(key: language, value: locale) in recorded.entries) {
    final folder = FakeAudio.voiceFolder(language);

    testWidgets('every text that is read has its recording, $language',
        (tester) async {
      FakeAudio.install();
      await pumpPage(tester, const SizedBox(), language: locale, width: 360);
      final texts = spokenTexts();
      final missing = <String>[];
      for (final text in texts) {
        final name = (await Voices.recordingOf(text, language))?.name;
        if (name == null || !File('$folder/$name.ogg').existsSync()) {
          missing.add(text);
        }
      }
      expect(missing, isEmpty);
      expect(texts.length, greaterThan(1490));

      // And none is left over from a text that was changed since.
      final index = jsonDecode(File('$folder/index.json').readAsStringSync())
          as Map<String, dynamic>;
      expect(index.keys.toSet().difference(texts), isEmpty);
      final files = {
        for (final file in Directory(folder).listSync())
          if (file.path.endsWith('.ogg'))
            file.uri.pathSegments.last.replaceAll('.ogg', ''),
      };
      expect(files, index.values.toSet());
    });

    test('nothing with a digit was left to the voice, $language', () {
      final made = jsonDecode(
              File('tool/voice/recorded/$language.json').readAsStringSync())
          as Map<String, dynamic>;
      final clips = made['clips'] as Map<String, dynamic>;
      expect(clips.length, greaterThan(1490));
      expect({for (final clip in clips.values) clip['reading']}
          .difference((made['readings'] as Map).keys.toSet()), isEmpty,
          reason: 'every recording says which reading it was cut from');
      final digit = RegExp(r'[0-9٠-٩०-९%°]|\b(km|kg|cm|mm|hz|psi)\b',
          caseSensitive: false);
      for (final MapEntry(key: name, value: clip) in clips.entries) {
        expect(digit.hasMatch(clip['said'] as String), isFalse,
            reason: '$name: ${clip['said']}');
      }
    });

    testWidgets('the device does not read a word, $language', (tester) async {
      final dog = AnimalRepository.familiarFirst.first;
      Future<int> readOn(Widget page, [Finder? tap]) async {
        final audio = FakeAudio.install();
        await pumpPage(tester, page,
            language: locale, width: 411, height: 915);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        if (tap != null) {
          await tester.tap(tap.first);
          for (var i = 0; i < 10; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }
        expect(audio.byDevice, 0, reason: '${page.runtimeType}');
        expect(audio.spokenIn.toSet(), {language},
            reason: '${page.runtimeType}');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(minutes: 1));
        return audio.spoken.length;
      }

      await readOn(const QuizStartPage());
      await readOn(const SoundGuessGamePage());
      await readOn(const ComparePage());
      await readOn(StagePage(animal: dog), find.byType(StageNote));
      await readOn(
          const DailyDiscoveryPage(), find.byIcon(Icons.volume_up_rounded));
      await readOn(AnimalInfoPage(animal: dog),
          find.byIcon(Icons.volume_up_rounded));

      // The six rows below "More".
      final details = FakeAudio.install();
      await pumpPage(tester, AnimalInfoPage(animal: dog),
          language: locale, width: 411, height: 3000);
      final before = find.byIcon(Icons.volume_up_rounded).evaluate().length;
      await tester.tap(find.text('info_more'.tr()));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      final speakers = find.byIcon(Icons.volume_up_rounded);
      expect(speakers.evaluate().length, before + 6);
      for (var i = 0; i < 6; i++) {
        await tester.tap(find.byIcon(Icons.volume_up_rounded).at(before + i));
        await tester.pump(const Duration(milliseconds: 200));
        await finishSpeech();
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(details.spoken, [
        for (final row in [
          dog.description, dog.size, dog.weight, //
          dog.lifespan, dog.habitat, dog.diet,
        ])
          row.tr(),
      ]);
      expect(details.byDevice, 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));

      // A whole quiz with its answers and its end.
      final quiz = await QuizHarness.pump(tester, language: locale);
      for (final speaker
          in find.byIcon(Icons.volume_up_rounded).evaluate().toList()) {
        await tester.tap(find.byWidget(speaker.widget));
        await tester.pump(const Duration(milliseconds: 200));
      }
      await quiz.finishQuiz(right: 5);
      for (var i = 0; i < 5; i++) {
        await finishSpeech();
        await tester.pump(const Duration(seconds: 1));
      }
      expect(quiz.said, containsAllInOrder(
          [
            'quiz_completed'.tr(),
            'result_correct_answers'
                .tr(namedArgs: {'count': '5', 'total': '5'}),
            'result_success_rate'.tr(namedArgs: {'percent': '100'}),
            'achievement_great_job'.tr(),
          ]));
      expect(quiz.audio.byDevice, 0);
      await quiz.close();
    });
  }

  group('a language that is not on the phone', () {
    final calls = <String>[];
    var there = false;

    setUp(() {
      calls.clear();
      there = false;
      Voices.setForTest({});
      TestWidgetsFlutterBinding.ensureInitialized()
          .defaultBinaryMessenger
          .setMockMethodCallHandler(Voices.channel, (call) async {
        calls.add('${call.method} ${(call.arguments as Map)['language']}');
        return call.method == 'index' && there
            ? jsonEncode({'Aslan': 'lion'})
            : null;
      });
    });

    test('is asked for and read by the device until it is there', () async {
      expect(await Voices.recordingOf('Aslan', 'tr'), isNull);
      expect(await Voices.recordingOf('Aslan', 'tr'), isNull);
      expect(calls, ['index tr', 'fetch tr']);

      // Google Play has brought it.
      there = true;
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
        Voices.channel.name,
        const StandardMethodCodec().encodeMethodCall(const MethodCall('arrived')),
        (_) {},
      );
      expect((await Voices.recordingOf('Aslan', 'tr'))?.name, 'lion');
      expect(calls.where((call) => call == 'fetch tr'), hasLength(1));
    });

    test('is not asked for when nobody has recorded it', () async {
      expect(await Voices.recordingOf('Lion', 'fr'), isNull);
      expect(calls, isEmpty);
    });

    test('is asked for again when the app comes back', () async {
      await Voices.prepare('tr');
      await Voices.prepare('tr');
      expect(calls.where((call) => call == 'fetch tr'), hasLength(2));
      there = true;
      await Voices.prepare('tr');
      await Voices.prepare('tr');
      expect(calls.where((call) => call == 'fetch tr'), hasLength(2));
      expect(calls.where((call) => call == 'index tr'), hasLength(3));
    });

    test('is known to be recorded', () => expect(Voices.recorded,
        recorded.keys.toSet(), reason: 'nobody else is fetched'));
  });

  testWidgets('a text without a recording is read by the device',
      (tester) async {
    final audio = FakeAudio.install();
    await tester.runAsync(() async {
      unawaited(NameReader().read('Aslan değil', 'tr'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    expect(audio.byDevice, 1);
    expect(audio.spoken, ['Aslan değil']);
  });
}
