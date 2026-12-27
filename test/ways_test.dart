import 'dart:io';

import 'package:animal_sounds_flutter/front/animal_card.dart';
import 'package:animal_sounds_flutter/front/filled_animal.dart';
import 'package:animal_sounds_flutter/front/front_bar.dart';
import 'package:animal_sounds_flutter/nature/board_button.dart';
import 'package:animal_sounds_flutter/map/shelf.dart';
import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/animals_page.dart';
import 'package:animal_sounds_flutter/pages/coloring_page.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:animal_sounds_flutter/pages/daily_discovery_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/gallery_page.dart';
import 'package:animal_sounds_flutter/pages/front_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/gear_page.dart';
import 'package:animal_sounds_flutter/pages/language_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/paint_choice_page.dart';
import 'package:animal_sounds_flutter/pages/paint_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/pages/remove_ads_page.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/pages/weekly_challenge_page.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/stage/animal_photo.dart';
import 'package:animal_sounds_flutter/today/day_photo.dart';
import 'package:animal_sounds_flutter/today/week_sheet.dart';
import 'package:animal_sounds_flutter/widgets/parent_gate_widget.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'parent_gate_helper.dart';

/// The way from the first page to another: what to tap, one after the other.
typedef _Way = List<Finder Function()>;

/// Every page of the app can be reached from the first page with a few taps,
/// and nothing the four tabs of 1.7.2 led to may be lost.
void main() {
  setUpAll(loadAppFonts);
  setUp(() {
    FakeAudio.install();
    PackageInfo.setMockInitialValues(
      appName: 'Animal Sounds',
      packageName: 'com.devork.animalsounds',
      version: '2.0.0',
      buildNumber: '18',
      buildSignature: '',
    );
  });
  tearDown(() => AdService().resetEntitlementForTesting());

  Finder word(String key) => find.text(key.tr());
  Finder icon(IconData icon) => find.byIcon(icon);

  Finder place(Place place) => find.byWidgetPredicate((widget) =>
      widget is Pressable && widget.semanticLabel == place.word.tr());
  Finder explore() => place(Place.explore);
  Finder paint() => place(Place.paint);
  Finder play() => place(Place.play);
  Finder card() => find.byType(AnimalCard).first;
  Finder door() => find.byType(AnimalPhoto);

  Finder home() => find.byType(HomeSign);
  Finder gear() => icon(Icons.settings_rounded);

  final ways = <Type, _Way>{
    FrontPage: [],
    AnimalsPage: [],
    StagePage: [card, door],
    AnimalInfoPage: [card, door, () => icon(Icons.menu_book_rounded)],
    MapPage: [explore],
    AnimalHomePage: [explore, home],
    AnimalListPage: [explore, () => icon(Icons.search_rounded)],
    PaintChoicePage: [paint],
    PaintPage: [paint, () => find.byType(FilledAnimal).first],
    ColoringPage: [
      paint,
      () => find.byType(FilledAnimal).first,
      () => icon(Icons.edit_rounded),
    ],
    TodayPage: [explore, () => word('today')],
    DailyDiscoveryPage: [
      explore,
      () => word('today'),
      () => find.byType(DayPhoto),
    ],
    WeeklyChallengePage: [
      explore,
      () => word('today'),
      () => find.byType(WeekSheet),
    ],
    GamesPage: [play],
    QuizStartPage: [play, () => word('game_quiz')],
    QuizPage: [
      play,
      () => word('game_quiz'),
      () => find.byType(BoardButton),
    ],
    SoundGuessGamePage: [play, () => word('game_sound_guess')],
    ComparePage: [play, () => word('game_compare')],
    AlbumPage: [explore, () => word('album')],
    FavoritesPage: [
      explore,
      () => word('album'),
      () => word('favorites_title'),
    ],
    GalleryPage: [explore, () => word('album'), () => word('gallery_title')],
    AchievementsPage: [
      explore,
      () => word('album'),
      () => word('achievements_title'),
    ],
    GearPage: [gear],
    RemoveAdsPage: [gear, () => find.byType(FilledButton)],
    ParentDashboardPage: [gear, () => word('parent_dashboard')],
    SettingsPage: [gear, () => word('settings')],
    LanguagePage: [
      gear,
      () => word('settings'),
      () => icon(Icons.language_rounded),
    ],
    CreditsPage: [gear, () => word('sound_credits')],
  };

  /// The first page and the map move all the time, so they never settle.
  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  test('every page of the app is in the list', () {
    final pages = {
      for (final file in Directory('lib/pages').listSync(recursive: true))
        if (file is File)
          for (final match
              in RegExp(r'^class ([A-Z]\w+Page) extends', multiLine: true)
                  .allMatches(file.readAsStringSync()))
            match[1]!,
    };
    expect(pages, {for (final page in ways.keys) '$page'});
  });

  for (final MapEntry(key: page, value: way) in ways.entries) {
    testWidgets('$page is ${way.length} taps away from the start',
        (tester) async {
      await pumpPage(tester, const FrontPage(),
          language: 'tr-TR', width: 360, adsRemoved: false);
      for (final door in way) {
        await tester.tap(door().hitTestable());
        await wait(tester);
        // A hand that taps at once means the card, not the door on it.
        await tester.pump(AnimalsPage.drumming);
        if (find.byType(ParentGateWidget).evaluate().isNotEmpty) {
          await passParentGate(tester);
          await wait(tester);
        }
      }
      expect(find.byType(page).hitTestable(), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    });
  }
}
