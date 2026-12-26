import 'dart:io';

import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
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

  /// These stand in a landscape instead of on paper.
  const landscapes = {'MapPage', 'AnimalHomePage', 'StagePage', 'GamesPage'};

  // The pages of phase 7: what a child taps there has a thick white rim.
  const rims = {'FrontPage', 'AnimalsPage', 'PaintChoicePage', 'PaintPage'};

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
      if (rims.contains(name)) {
        if (find.byType(TouchFrame).evaluate().isEmpty) note('no white rim');
      } else if (name != 'GamesPage' &&
          find.byType(LogButton).evaluate().isEmpty) {
        note('no button of wood');
      }
      if (!landscapes.contains(name) &&
          find.byType(KraftPaper).evaluate().isEmpty) {
        note('no paper');
      }
      flaws(tester).forEach(note);
      // Stricter with what stands at the edge of a list.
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
      expect(wrong, isEmpty);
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

    test('its colours are gone', () {
      for (final file in ['colors/colors.dart', 'styles.dart']) {
        expect(File('lib/utils/$file').existsSync(), isFalse, reason: file);
      }
      expect(filesWith(RegExp(r'\b(AppColors|AppTextStyles)\b')), isEmpty);
    });

    test('pages and messages of their own', () {
      expect(filesWith('AlertDialog('), {'question.dart'});
      expect(filesWith(RegExp(r'[^a-zA-Z]SnackBar\(')), {'note.dart'});
      expect(filesWith(RegExp(r'[^a-zA-Z](Sliver)?AppBar\(')), isEmpty);
      expect(filesWith(RegExp(r'[^a-zA-Z]Card\(')), isEmpty);
    });

    // Whoever opens a window from a new place looks at it in
    // window_moments.dart first, then counts it here.
    test('windows from new places', () {
      final opener = RegExp(r'\b(show(Dialog|General|Modal|About|Time|Date|'
          r'License|Cupertino|Bottom|Menu|Search|Adaptive)\w*(<[^>(]+>)?|'
          r'(Popup|Dropdown)\w*(Button|Menu)\w*(<[^>(]+>)?)\(');
      final openers = {
        for (final MapEntry(key: path, value: source) in sources.entries)
          if (opener.allMatches(source).length case final count when count > 0)
            path.split('/').last: count,
      };
      expect(openers, {
        'achievement_unlock_dialog.dart': 1,
        'animal_chooser.dart': 1,
        'gear_page.dart': 1,
        'leave_painting_dialog.dart': 1,
        'parent_gate_widget.dart': 2,
        'question.dart': 1,
        'quiz_results.dart': 1,
        'recorder_sheet.dart': 1,
        'settings.dart': 1,
      });
    });
  });
}
