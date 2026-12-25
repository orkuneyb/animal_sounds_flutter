import 'dart:io';

import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_pages.dart';
import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'look.dart';

/// Every page is made of the wood and the paper of 2.0, so that the look of
/// 1.x does not come back with the next page.
void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);

  /// Pages that still wear the old look. The list only gets shorter.
  const stillOld = {
    'AnimalInfoPage', 'FavoritesPage', 'QuizStartPage', //
    'QuizPage', 'SoundGuessGamePage', 'ComparePage', //
    'ColoringPage', 'GalleryPage', 'AchievementsPage', //
    'WeeklyChallengePage', 'DailyDiscoveryPage', //
    'SettingsPage', 'ParentDashboardPage', 'RemoveAdsPage', 'CreditsPage', //
  };

  /// These stand in a landscape instead of on paper.
  const landscapes = {'MapPage', 'AnimalHomePage', 'StagePage', 'GamesPage'};

  Future<List<String>> wrongWith(
      WidgetTester tester, Widget Function() page) async {
    final name = '${page().runtimeType}', wrong = <String>[];
    for (final (language, screen) in const [
      ('de-DE', Size(360, 640)),
      ('ar-SA', Size(411, 915)),
      ('ru-RU', Size(800, 1280)),
    ]) {
      await pumpPage(tester, page(),
          language: language,
          width: screen.width,
          height: screen.height,
          devicePixelRatio: 1,
          // One time with the banner and the offer to remove it.
          adsRemoved: language != 'de-DE');
      void note(String fault) => wrong.add('$language: $fault');
      if (find.byType(AppBar).evaluate().isNotEmpty) note('an app bar');
      if (find.byType(Card).evaluate().isNotEmpty) note('a card of Material');
      if (find.byType(LogButton).evaluate().isEmpty) note('no button of wood');
      if (!landscapes.contains(name) &&
          find.byType(KraftPaper).evaluate().isEmpty) {
        note('no paper');
      }
      faintTexts(tester).forEach(note);
      namelessButtons(tester).forEach(note);
      final room = await androidTapTargetGuideline.evaluate(tester);
      if (!room.passed) note(room.reason!);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    return wrong;
  }

  for (final page in appPages) {
    final name = '${page().runtimeType}';
    testWidgets('$name is made of wood and paper', (tester) async {
      final wrong = await wrongWith(tester, page);
      stillOld.contains(name)
          ? expect(wrong, isNotEmpty, reason: '$name is done: off the list')
          : expect(wrong, isEmpty);
    });
  }

  group('nobody goes back to the old look:', () {
    final sources = {
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          file.path.replaceAll(r'\', '/'): file.readAsStringSync(),
    };

    Set<String> filesWith(Pattern pattern) => {
          for (final MapEntry(key: path, value: source) in sources.entries)
            if (source.contains(pattern)) path.split('/').last,
        };

    /// Files that still use the old colours. The list only gets shorter.
    const old = {
      'animal.dart', //
      'animal_info_page.dart', 'comparison_bar_widget.dart',
      'favorites_page.dart', 'quiz_start_page.dart', //
      'quiz_page.dart', 'sound_guess_game_page.dart', 'compare_page.dart', //
      'coloring_page.dart', 'gallery_page.dart', 'achievements_page.dart',
      'weekly_challenge_page.dart', 'daily_discovery_page.dart',
      'streak_calendar_widget.dart', //
      'settings.dart', 'parent_dashboard_page.dart', 'remove_ads_page.dart',
      'credits_page.dart', 'more_apps_card.dart', 'matching_pair.dart', //
      'achievement_unlock_dialog.dart', 'leave_painting_dialog.dart',
      'parent_gate_widget.dart', 'promo_card.dart', 'rating_invite_card.dart',
      'recorder_sheet.dart', 'rewarded_ad_button.dart',
      'voice_recorder_widget.dart',
    };

    test('its colours', () {
      expect(filesWith(RegExp(r'utils/(colors/colors|styles)\.dart')), old);
    });

    test('windows and messages of their own', () {
      expect(filesWith('AlertDialog(').difference(old), {'question.dart'});
      expect(filesWith(RegExp(r'[^a-zA-Z]SnackBar\('))
          .difference({...old, 'link_failed_message.dart'}), {'note.dart'});
      expect(filesWith('AppBar(').difference(old), isEmpty);
    });
  });
}
