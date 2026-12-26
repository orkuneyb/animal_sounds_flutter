import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/remove_ads_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/pages/weekly_challenge_page.dart';
import 'package:animal_sounds_flutter/widgets/whole_words.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';

/// Texts in narrow places: a word is made smaller and never cut in two.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);

  const style = TextStyle(fontFamily: 'Nunito', fontSize: 20);

  Future<void> show(WidgetTester tester, Widget text, double width) =>
      tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(width: width, child: IntrinsicHeight(child: text)),
        ),
      ));

  testWidgets('a text whose words fit looks as it always did', (tester) async {
    const text = 'I live in the forest';
    await show(tester, const Text(text, style: style), 120);
    final plain = tester.getRect(find.text(text));
    await show(tester, WholeWords(text, style: style), 120);
    expect(tester.getRect(find.text(text)), plain);
    expect(plain.height, greaterThan(style.fontSize! * 2));
  });

  testWidgets('a word that is too long is made smaller', (tester) async {
    const text = 'Deniz kaplumbağası';
    await show(tester, const Text(text, style: style), 90);
    expect(brokenWords(tester), isNotEmpty);
    await show(tester, WholeWords(text, style: style), 90);
    expect(brokenWords(tester), isEmpty);
    final words = tester.getRect(find.byType(WholeWords));
    final drawn = tester.getRect(find.text(text));
    expect(drawn.width, lessThanOrEqualTo(90.01));
    expect(drawn.height, moreOrLessEquals(words.height, epsilon: .1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a smaller text is still found by a finger', (tester) async {
    var taps = 0;
    await show(
      tester,
      GestureDetector(
        onTap: () => taps++,
        child: WholeWords('Peygamberdevesi', style: style),
      ),
      90,
    );
    await tester.tap(find.text('Peygamberdevesi'));
    expect(taps, 1);
  });

  testFits('the games', () => const GamesPage());
  testFits('the page of today', () => const TodayPage());
  testFits('the weekly challenges', () => const WeeklyChallengePage());
  testFits('the page without ads', () => const RemoveAdsPage());
}
