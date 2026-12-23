import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/utils/search_text.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart' show languages;

void main() {
  test('a Turkish name is found however it is typed', () {
    for (final typed in ['inek', 'İnek', 'INEK', 'ınek', ' inek ']) {
      expect(searchText('İnek'), contains(searchText(typed)), reason: typed);
    }
    expect(searchText('Köpekbalığı'), contains(searchText('kopekbaligi')));
    expect(searchText('Karınca'), contains(searchText('karin')));
    expect(searchText('Karınca'), isNot(contains(searchText('karga'))));
  });

  test('accents may be left out in the other languages', () {
    expect(searchText('Löwe'), 'lowe');
    expect(searchText('León'), 'leon');
    expect(searchText('Leão'), 'leao');
    expect(searchText('Ёж'), searchText('еж'));
    expect(searchText('أسد'), searchText('اسد'));
    expect(searchText('चिड़िया'), searchText('चिडिया'));
  });

  for (final language in languages) {
    test('every name is found in small and large letters in $language', () {
      final texts = jsonDecode(
        File('assets/translations/$language.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final name in (texts['animal_names'] as Map).values.cast<String>()) {
        expect(searchText(name), isNotEmpty);
        expect(searchText(name.toLowerCase()), searchText(name));
        expect(searchText(name.toUpperCase()), searchText(name));
      }
    });
  }
}
