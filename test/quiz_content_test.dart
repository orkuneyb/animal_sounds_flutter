import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/repositories/quiz_repository.dart';
import 'package:animal_sounds_flutter/services/sound_traits.dart';
import 'package:flutter_test/flutter_test.dart';

const languages = [
  'en-US', 'tr-TR', 'ru-RU', 'pt-BR', 'hi-IN', 'es-ES', 'ar-SA', 'de-DE', //
];

/// The text behind [key], which may be nested ("animal_facts.bee_fact").
String textOf(Map<String, dynamic> texts, String key) =>
    key.split('.').fold<dynamic>(texts, (node, part) => node[part]) as String;

void main() {
  // Without EasyLocalization, .tr() returns the key itself, so the questions
  // below carry translation keys instead of texts.
  Map<int, List<String>> optionKeys() =>
      {for (final q in QuizRepository.allQuestions()) q.id: q.options};

  test('the right answer lands on every position, the first one too', () {
    final counts = [0, 0, 0, 0];
    for (var i = 0; i < 40; i++) {
      for (final question in QuizRepository.allQuestions()) {
        counts[question.correctOptionIndex]++;
      }
    }
    // 1360 questions, so about 340 for each position.
    for (final count in counts) {
      expect(count, greaterThan(200), reason: '$counts');
    }
  });

  for (final language in languages) {
    test('every question has four different options in $language', () {
      final texts = jsonDecode(
        File('assets/translations/$language.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final question in QuizRepository.allQuestions()) {
        final reason = '$language question ${question.id}';
        expect(textOf(texts, question.question), isNotEmpty, reason: reason);
        expect(question.options, contains(question.correctAnswer),
            reason: reason);
        final options = {for (final key in question.options) textOf(texts, key)};
        expect(options, hasLength(4), reason: '$reason: $options');
      }
    });
  }

  test('a sound question has one answer a child can hear', () {
    String animal(String key) => key.split('.').last;
    final asked = QuizRepository.allQuestions()
        .where((q) => q.question == 'quiz_questions.which_animal_sound');
    expect(asked, isNotEmpty);
    for (final question in asked) {
      final answer = animal(question.correctAnswer);
      expect(question.soundPath, 'assets/animal_sounds/$answer.mp3');
      expect(question.imagePath, isNull, reason: 'it would show the answer');
      expect(notGuessable, isNot(contains(answer)));
      for (final option in question.options.map(animal)) {
        if (option == answer) continue;
        expect(soundAlike(answer, option), isFalse,
            reason: 'question ${question.id}: $answer and $option');
        // A rooster is a bird, too, and the monkey sounds a little like a crow.
        expect([answer, option], isNot(['rooster', 'bird']));
        expect([answer, option], isNot(['monkey', 'bird']));
      }
    }
  });

  test('question ids are unique', () {
    expect(optionKeys(), hasLength(QuizRepository.allQuestions().length));
  });

  test('no wrong option is also true for the elephant or the bee', () {
    expect(optionKeys()[12], unorderedEquals([
      'animal_facts.elephant_fact',
      'animal_facts.giraffe_fact',
      'animal_facts.bee_fact',
      'animal_facts.snake_fact',
    ]));
    expect(optionKeys()[22], unorderedEquals([
      'animal_facts.bee_fact2',
      'animal_facts.crocodile_fact2',
      'animal_facts.bird_fact',
      'animal_facts.frog_fact',
    ]));
  });
}
