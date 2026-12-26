import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/games/animal_chooser.dart';
import 'package:animal_sounds_flutter/games/quiz_results.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/question.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animals_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/widgets/achievement_unlock_dialog.dart';
import 'package:animal_sounds_flutter/widgets/leave_painting_dialog.dart';
import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:animal_sounds_flutter/widgets/recorder_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import 'app_pages.dart';
import 'audio_fakes.dart';
import 'layout_harness.dart';

/// The three buttons of the phone stand on the ground of the page and not on a
/// white bar of their own. They have to be seen there.
void main() {
  setUpAll(loadAppFonts);
  setUp(() {
    FakeAudio.install();
    PackageInfo.setMockInitialValues(
        appName: 'a', packageName: 'b', version: '2.0.0', buildNumber: '18',
        buildSignature: '');
  });

  const bar = 48.0, screen = Size(360, 760);

  Future<void> open(WidgetTester tester, Widget page, {double below = bar}) async {
    await pumpPage(tester, page,
        language: 'tr-TR',
        width: screen.width,
        height: screen.height,
        systemBar: below,
        devicePixelRatio: 1);
    // The pictures come from real files.
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  double light(int channel) {
    final share = channel / 255;
    return share <= .04045
        ? share / 12.92
        : pow((share + .055) / 1.055, 2.4).toDouble();
  }

  double luminance(num r, num g, num b) =>
      .2126 * light(r.round()) + .7152 * light(g.round()) + .0722 * light(b.round());

  /// How well a button can be told from the page behind it, for the share of
  /// the bar where that is hardest. Android draws the dark ones as a black of
  /// 60%, the light ones white.
  Future<double> contrast(WidgetTester tester) async {
    final dark = SystemChrome.latestStyle!.systemNavigationBarIconBrightness ==
        Brightness.dark;
    final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
    late ByteData pixels;
    await tester.runAsync(() async {
      final image = await layer.toImage(
          Rect.fromLTWH(0, screen.height - bar, screen.width, bar));
      pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      image.dispose();
    });
    final found = <double>[];
    for (var at = 0; at < pixels.lengthInBytes; at += 4) {
      final r = pixels.getUint8(at),
          g = pixels.getUint8(at + 1),
          b = pixels.getUint8(at + 2);
      final ground = luminance(r, g, b);
      final sign = dark ? luminance(r * .4, g * .4, b * .4) : 1.0;
      found.add((max(ground, sign) + .05) / (min(ground, sign) + .05));
    }
    found.sort();
    return found[found.length ~/ 10];
  }

  void expectNoBar(String where) {
    final style = SystemChrome.latestStyle!;
    expect(style.systemNavigationBarColor, Colors.transparent, reason: where);
    expect(style.systemNavigationBarContrastEnforced, isFalse, reason: where);
  }

  Future<void> expectReadable(WidgetTester tester, String where) async {
    expectNoBar(where);
    expect(await contrast(tester), greaterThan(2.5), reason: where);
  }

  final pages = <String, Widget Function()>{
    for (final page in appPages)
      // Always stands on the wooden board of the FrontPage.
      if (page() is! AnimalsPage) '${page().runtimeType}': page,
    for (final home in AnimalHome.values) ...{
      'the map at $home': () => MapPage(start: AnimalHome.values.indexOf(home)),
      'the home $home': () => AnimalHomePage(home),
      'a stage in $home': () => StagePage(
          animal:
              AnimalRepository.animals.firstWhere((a) => a.home == home)),
    },
  };

  for (final MapEntry(key: name, value: page) in pages.entries) {
    testWidgets('the buttons can be seen on $name', (tester) async {
      await open(tester, page());
      await expectReadable(tester, name);
      await close(tester);
    });
  }

  final lion = AnimalRepository.animals.first;
  final windows = <String, void Function(BuildContext context)>{
    'a question': (context) =>
        askOnPaper(context, title: 'a', text: 'b', no: 'c', yes: 'd'),
    'the way out of a painting': LeavePaintingDialog.show,
    'the parental gate': ParentGateWidget.showAsDialog,
    'the parental gate from below': ParentGateWidget.showAsBottomSheet,
    'the recorder': (context) => showRecorderSheet(context, lion),
    'the choice of an animal': chooseAnimal,
    'a new badge': (context) => showAchievementUnlockDialog(
        context, context.read<AchievementProvider>().achievements.first),
    'the result of a quiz': (context) => showQuizResults(context,
        score: 3,
        total: 5,
        onFinish: (_) {},
        onAgain: (_) {},
        onAdStarted: () {}),
  };
  for (final MapEntry(key: name, value: show) in windows.entries) {
    testWidgets('the buttons can be seen under $name', (tester) async {
      // One page with a light and one with a dark ground.
      for (final page in const [_Paper(), MapPage()]) {
        await open(tester, page);
        show(tester.element(find.byType(page.runtimeType)));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        await expectReadable(tester, '$name over ${page.runtimeType}');
        await close(tester);
      }
    });
  }

  test('every window says what its buttons stand on', () {
    final opens = RegExp(r'\bshow(Dialog|ModalBottomSheet|GeneralDialog|'
        r'TimePicker|AboutDialog|DatePicker)\b[<(]');
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final code = file.readAsStringSync();
      expect('SystemBars('.allMatches(code).length,
          greaterThanOrEqualTo(opens.allMatches(code).length),
          reason: file.path);
    }
  });

  testWidgets('where the page ends above the bar, the bar keeps its wood',
      (tester) async {
    // Up to Android 9, see android:navigationBarColor in styles.xml.
    await open(tester, const _Paper(), below: 0);
    final style = SystemChrome.latestStyle!;
    expect(style.systemNavigationBarColor, isNull);
    expect(style.systemNavigationBarIconBrightness, Brightness.light);
    await close(tester);
  });
}

class _Paper extends StatelessWidget {
  const _Paper();

  @override
  Widget build(BuildContext context) =>
      const PaperPage(title: 'paper', child: SizedBox());
}
