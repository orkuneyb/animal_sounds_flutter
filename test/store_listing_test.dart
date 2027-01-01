import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The texts of the page on Google Play, in `scripts/store_assets`.
void main() {
  Map<String, dynamic> read(String path) =>
      jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  final listing = read('scripts/store_assets/listing.json');

  test('there is a text for every language of the app', () {
    final languages = Directory('assets/translations')
        .listSync()
        .map((file) => file.uri.pathSegments.last.split('.').first);
    expect(listing.keys, unorderedEquals(languages));
  });

  for (final MapEntry(key: language, :value) in listing.entries) {
    final texts = (value as Map).cast<String, String>();

    test('the texts in $language are not longer than Google Play allows', () {
      expect(texts['title']!.length, lessThanOrEqualTo(30));
      expect(texts['short']!.length, lessThanOrEqualTo(80));
      expect(texts['full']!.length, lessThanOrEqualTo(4000));
    });

    test('the games in $language are called what the app calls them', () {
      final app = read('assets/translations/$language.json');
      for (final key in ['sound_guess_title', 'quiz', 'you_try']) {
        expect(texts['full'], contains('• ${app[key]}'), reason: key);
      }
    });

    test('the plain file holds the texts in $language', () {
      final plain = File('store_listings.txt')
          .readAsStringSync()
          .replaceAll('\r\n', '\n');
      for (final text in texts.values) {
        expect(plain, contains('\n$text\n'));
      }
    });
  }
}
