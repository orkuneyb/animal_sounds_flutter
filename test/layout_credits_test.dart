import 'dart:convert';

import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';

const generatedAuthor = 'OpenSpeaker (ElevenLabs sound effects)';

Credit credit({
  String author = 'Ana (Freesound)',
  String license = 'CC0',
  String url = '',
}) =>
    Credit(
      animal: 'lion',
      kind: 'sound',
      author: author,
      license: license,
      licenseUrl: url,
    );

void main() {
  setUpAll(loadAppFonts);

  test('a credit line has no doubled, empty or missing parts', () {
    expect(
      credit(author: generatedAuthor, license: 'AI-generated').line,
      '$generatedAuthor · AI-generated',
    );
    expect(credit(author: '', license: 'AI-generated').line, 'AI-generated');
    expect(credit(license: '').line, 'Ana (Freesound)');
    expect(credit(license: 'CC BY 4.0').line, 'Ana (Freesound) · CC BY 4.0');

    // Attribution licences keep their name and address.
    expect(
      credit(
        license: 'CC BY 4.0',
        url: 'https://creativecommons.org/licenses/by/4.0/',
      ).line,
      'Ana (Freesound) · CC BY 4.0 · creativecommons.org/licenses/by/4.0',
    );
    expect(
      credit(url: 'https://creativecommons.org/publicdomain/zero/1.0/').line,
      'Ana (Freesound) · CC0',
    );
  });

  for (final language in languages) {
    testWidgets('generated sounds are named clearly in $language',
        (tester) async {
      final credits = jsonEncode([
        {
          'animal': 'lion',
          'kind': 'image',
          'author': 'Ana (Wikimedia Commons)',
          'license': 'CC BY 4.0',
          'license_url': 'https://creativecommons.org/licenses/by/4.0/',
        },
        {
          'animal': 'lion',
          'kind': 'sound',
          'author': generatedAuthor,
          'license': 'AI-generated',
          'license_url': '',
        },
      ]);
      for (final scale in textScales) {
        await pumpPage(tester, const CreditsPage(),
            language: language,
            width: 320,
            textScale: scale,
            credits: credits);

        expect(find.textContaining(generatedAuthor), findsOneWidget);
        expect(find.textContaining('$generatedAuthor ·'), findsNothing);
      }
    });
  }
}
