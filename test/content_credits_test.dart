import 'dart:convert';

import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart' show Text;
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  /// The credits page for one generated sound by [author], in [language].
  Future<void> pumpCredit(
    WidgetTester tester,
    String language,
    String author,
  ) =>
      pumpPage(
        tester,
        const CreditsPage(),
        language: language,
        width: 360,
        credits: jsonEncode([
          {
            'animal': 'lion',
            'kind': 'sound',
            'author': author,
            'license': 'AI-generated',
            'license_url': '',
          },
        ]),
      );

  for (final language in languages) {
    testWidgets('generated sounds are marked in the words of $language',
        (tester) async {
      for (final author in const ['', 'OpenSpeaker', 'AI-generated (Tool)']) {
        await pumpCredit(tester, language, author);
        final label = 'ai_generated_sound'.tr();
        expect(label, isNot('ai_generated_sound'));
        final line = tester
            .widget<Text>(find.textContaining('${'credit_sound'.tr()}: '))
            .data!;
        expect(label.allMatches(line), hasLength(1), reason: line);
        expect(line, contains(author));
        // The raw licence name must not stand next to its translation.
        if (language != 'en-US' && !author.startsWith('AI')) {
          expect(line, isNot(contains('AI-generated')));
        }
      }
    });

    testWidgets('sounds put together are marked in the words of $language',
        (tester) async {
      const makers = 'fcsimba, bajko, Mikes-MultiMedia (Freesound), earshot';
      for (final scale in textScales) {
        await pumpPage(
          tester,
          const CreditsPage(),
          language: language,
          width: 320,
          textScale: scale,
          credits: jsonEncode([
            {
              'animal': 'chameleon',
              'kind': 'sound',
              'author': makers,
              'license': 'CC0',
              'license_url': '',
              'put_together': true,
            },
            {
              'animal': 'lion',
              'kind': 'sound',
              'author': 'Ana (Freesound)',
              'license': 'CC0',
              'license_url': '',
            },
          ]),
        );
        final label = 'put_together_sound'.tr();
        expect(label, isNot('put_together_sound'));
        // Once, with the names and the licence, and not at the other sound.
        final line =
            tester.widget<Text>(find.textContaining(label)).data!;
        expect(label.allMatches(line), hasLength(1), reason: line);
        expect(line, contains('$makers · CC0'));
      }
    });
  }
}
