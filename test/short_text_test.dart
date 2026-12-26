import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/games/game_board.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:animal_sounds_flutter/widgets/short_text.dart';
import 'package:animal_sounds_flutter/widgets/whole_words.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'layout_harness.dart';
import 'system_bar_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  Future<String> shown(WidgetTester tester, String text, double width) async {
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox(
          width: width,
          child: ShortText(text,
              lines: 2,
              style: const TextStyle(fontFamily: 'Nunito', fontSize: 14)),
        ),
      ),
    ));
    return tester.widget<Text>(find.byType(Text)).data!;
  }

  testWidgets('a text is shown whole, else its first sentence, else cut '
      'after a word', (tester) async {
    const text = 'I am a lion. I am known as the king of all of Africa.';
    expect(await shown(tester, text, 400), text);
    expect(await shown(tester, text, 120), 'I am a lion.');
    const long = 'I am a small, shiny kingfisher with blue feathers. I dive.';
    final cut = await shown(tester, long, 120);
    expect(cut, endsWith('…'));
    final words = cut.substring(0, cut.length - 1);
    expect(long, startsWith(words));
    expect(long[words.length], anyOf(' ', ','));
    expect(words, isNot(endsWith(',')));
  });

  testWidgets('a line ends after a hyphen before letters get smaller',
      (tester) async {
    await shown(tester, 'Sou um cão-selvagem-africano.', 130);
    expect(tester.widget<Text>(find.byType(Text)).style!.fontSize, 14);
  });

  for (final language in languages) {
    final words = jsonDecode(
            File('assets/translations/$language.json').readAsStringSync())
        as Map<String, dynamic>;

    testWidgets('no favourite is cut within a word in $language',
        (tester) async {
      for (final width in phoneWidths) {
        await pumpPage(tester, const FavoritesPage(),
            language: language, width: width, height: 30000);
        final favorites = tester
            .element(find.byType(FavoritesPage))
            .read<FavoritesProvider>()
          ..clearFavorites();
        for (final animal in AnimalRepository.animals) {
          favorites.toggleFavorite(animal.index);
        }
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        var seen = 0;
        for (final animal in AnimalRepository.animals) {
          final whole = words[animal.description] as String;
          final name = find.text(animal.name.tr());
          if (name.evaluate().isEmpty) continue;
          final short = find.descendant(
              of: find
                  .ancestor(of: name, matching: find.byType(Column))
                  .first,
              matching: find.byType(ShortText));
          final text = find.descendant(of: short, matching: find.byType(Text));
          final data = tester.widget<Text>(text).data!;
          final said = data.replaceAll('…', '');
          expect(whole, startsWith(said), reason: '$width');
          if (said.length < whole.length) {
            expect(whole[said.length], matches(RegExp(r'[\s,;:]')),
                reason: '$width $data');
          }
          final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(of: text, matching: find.byType(RichText)));
          expect(paragraph.didExceedMaxLines, isFalse, reason: '$width $data');
          seen++;
        }
        expect(seen, greaterThan(100));
      }
      await close(tester);
    });

    testWidgets('no word is cut in two in the favourites in $language',
        (tester) async {
      final broken = <String>{};
      for (final width in phoneWidths) {
        for (final scale in textScales) {
          await pumpPage(tester, const FavoritesPage(),
              language: language,
              width: width,
              height: 40000,
              textScale: scale);
          final favorites = tester
              .element(find.byType(FavoritesPage))
              .read<FavoritesProvider>()
            ..clearFavorites();
          for (final animal in AnimalRepository.animals) {
            favorites.toggleFavorite(animal.index);
          }
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.byType(WholeWords).evaluate().length, greaterThan(100));
          broken.addAll([
            for (final word in brokenWords(tester)) '$width, ${scale}x: $word',
          ]);
        }
      }
      expect(broken, isEmpty);
      await close(tester);
    });

    testWidgets('the sheet at the start of a game ends above the button '
        'when the phone lies down in $language', (tester) async {
      installBanners();
      for (final screen in const [Size(740, 360), Size(640, 360)]) {
        await pumpPage(tester, const QuizStartPage(),
            language: language,
            width: screen.width,
            height: screen.height,
            adsRemoved: false);
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(BannerAdWidget), findsOneWidget);
        final view = tester.getRect(find.byType(SingleChildScrollView));
        for (final game in ['quiz', 'sound_guess']) {
          await tester.tap(find.byType(GameBoard).at(game == 'quiz' ? 0 : 1));
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('${game}_description'.tr()), findsOneWidget);
          final sheet = tester.getRect(find.byType(PaperSheet));
          // Its shadow is 3 below it.
          expect(sheet.bottom + 3, lessThanOrEqualTo(view.bottom),
              reason: '$screen $game');
          expect(sheet.top, greaterThanOrEqualTo(view.top),
              reason: '$screen $game');
        }
      }
      await close(tester);
      AdService().resetEntitlementForTesting();
    });
  }
}
