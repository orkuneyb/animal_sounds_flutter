import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/utils/local_numbers.dart';
import 'package:flutter_test/flutter_test.dart';
// Comes with easy_localization, which calls this itself at the start.
// ignore: depend_on_referenced_packages
import 'package:intl/date_symbol_data_local.dart';

/// Numbers and days are written as a parent of that language writes them.
void main() {
  setUpAll(initializeDateFormatting);

  test('a number has the decimal sign of its language', () {
    for (final locale in ['en_US', 'hi_IN', 'ar_SA']) {
      expect(localNumber(3.5, locale), '3.5', reason: locale);
    }
    for (final locale in ['tr_TR', 'de_DE', 'es_ES', 'pt_BR', 'ru_RU']) {
      expect(localNumber(3.5, locale), '3,5', reason: locale);
    }
    expect(localNumber(21, 'de_DE'), '21');
    expect(localNumber(0, 'de_DE', always: true), '0,0');
  });

  test('a heavy animal weighs tons, not thousands of kilograms', () {
    expect(weightLabel(5500, 'en_US'), '5.5 t');
    expect(weightLabel(5500, 'tr_TR'), '5,5 t');
    expect(weightLabel(140000, 'tr_TR'), '140 t');
    expect(weightLabel(999, 'tr_TR'), '999 kg');
  });

  test('a day is written in the order of its language', () {
    final day = DateTime(2026, 12, 25, 14, 30);
    expect(localMoment(day, 'de_DE'), '25.12.2026 14:30');
    expect(localMoment(day, 'tr_TR'), '25.12.2026 14:30');
    expect(localMoment(day, 'pt_BR'), '25/12/2026 14:30');
    expect(localMoment(day, 'en_US'), '12/25/2026 14:30');
  });

  test('no credit holds a word of only one language', () {
    for (final path in ['assets/credits.json', 'docs/credits/credits.json']) {
      for (final row in jsonDecode(File(path).readAsStringSync()) as List) {
        expect((row as Map)['author'], isNot(contains('(ABD)')), reason: path);
      }
    }
  });
}
