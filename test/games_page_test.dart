import 'package:animal_sounds_flutter/games/game_board.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/paint_choice_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'fakes/fake_ad_breaks.dart';
import 'layout_harness.dart';
import 'screen_sizes.dart';

/// The list of games: four boards, each opens its game.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);
  tearDown(() => AdService().resetEntitlementForTesting());

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  }

  const doors = {
    'game_quiz': QuizStartPage,
    'game_sound_guess': SoundGuessGamePage,
    'game_compare': ComparePage,
    'game_coloring': PaintChoicePage,
  };

  for (final language in ['tr-TR', 'ar-SA']) {
    testWidgets('every board opens its game in $language', (tester) async {
      for (final MapEntry(key: word, value: page) in doors.entries) {
        await pumpPage(tester, const GamesPage(),
            language: language, width: 360);
        await tester.tap(find.widgetWithText(GameBoard, word.tr()));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(page), findsOneWidget);
        await close(tester);
      }
    });
  }

  testWidgets('a tap while an ad opens starts no game below it',
      (tester) async {
    final breaks = FakeAdBreaks(hold: true);
    await pumpPage(tester, const GamesPage(),
        language: 'tr-TR', width: 360, breaks: breaks);
    breaks.take();
    expect(breaks.adOpens, isTrue);
    await tester.tap(find.byType(GameBoard).first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(QuizStartPage), findsNothing);
    await close(tester);
  });

  testWidgets('without ads the boards take the room of the banner',
      (tester) async {
    Future<double> height({required bool adsRemoved}) async {
      await pumpPage(tester, const GamesPage(),
          language: 'tr-TR', width: 360, height: 520, adsRemoved: adsRemoved);
      final height = tester.getSize(find.byType(GameBoard).first).height;
      await close(tester);
      return height;
    }

    final withAds = await height(adsRemoved: false);
    expect(await height(adsRemoved: true), greaterThanOrEqualTo(withAds + 20));
  });

  testWidgets('all boards are in view on every phone, and large',
      (tester) async {
    for (final (size, bars) in screenSizes) {
      for (final language in languages) {
        await pumpPage(tester, const GamesPage(),
            language: language,
            width: size.width,
            height: size.height,
            systemBar: bars.bottom,
            textScale: 1.3,
            adsRemoved: false);
        expect(tester.takeException(), isNull, reason: '$size $language');
        final boards = [
          for (final element in find.byType(GameBoard).evaluate())
            tester.getRect(find.byWidget(element.widget)),
        ];
        expect(boards, hasLength(4));
        // All in a row where two rows would be slits.
        expect({for (final board in boards) board.top}, hasLength(
            size.width > 2 * size.height ? 1 : lessThanOrEqualTo(2)),
            reason: '$size');
        for (final board in boards) {
          expect(board.shortestSide, greaterThanOrEqualTo(90),
              reason: '$size $board');
          expect(board.height, lessThanOrEqualTo(board.width * 1.26),
              reason: '$size $board');
          // Lower screens scroll.
          if (size.height >= 640) {
            expect(board.bottom, lessThanOrEqualTo(size.height - bars.bottom),
                reason: '$size $board');
          }
        }
        await close(tester);
        AdService().resetEntitlementForTesting();
      }
    }
  });
}
