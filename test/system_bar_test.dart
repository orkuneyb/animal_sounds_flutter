import 'dart:io';

import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/pages/collection_page.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/gallery_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/pages/remove_ads_page.dart';
import 'package:animal_sounds_flutter/pages/search_page.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart';
import 'quiz_harness.dart' show QuizHarness;
import 'system_bar_harness.dart';

/// Android 15 and later draw the app behind the navigation bar of the system.
/// Nothing to read or to tap may end up under it.
void main() {
  /// A small phone, and a tablet upright and sideways. A phone stays upright.
  const screens = [Size(360, 640), Size(800, 1280), Size(1280, 800)];

  /// The bar with three buttons, and a higher one, so that no page gets away
  /// with a fixed space that happens to be as high as the bar.
  const bars = [48.0, 80.0];

  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);
  tearDown(() => AdService().resetEntitlementForTesting());

  /// Opens [page] on every screen with every bar.
  Future<void> everywhere(
    WidgetTester tester,
    Widget page,
    Future<void> Function(double limit, String where) check, {
    String language = 'de-DE',
    bool adsRemoved = true,
  }) async {
    for (final screen in screens) {
      for (final bar in bars) {
        await pumpPage(tester, page,
            language: language,
            width: screen.width,
            height: screen.height,
            systemBar: bar,
            adsRemoved: adsRemoved);
        await check(screen.height - bar, '$screen with a bar of $bar');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(minutes: 1));
      }
    }
  }

  void testEnd(
    String name,
    Widget page, {
    Future<void> Function(WidgetTester tester)? prepare,
    bool adsRemoved = true,
  }) =>
      testWidgets('the end of $name', (tester) async {
        await everywhere(tester, page, adsRemoved: adsRemoved,
            (limit, where) async {
          await prepare?.call(tester);
          final whole = find.byWidget(page);
          await scrollToEnd(tester, whole);
          expect(lowestEdge(whole), lessThanOrEqualTo(limit), reason: where);
        });
      });

  group('stays above the bar:', () {
    testEnd('the achievements', const AchievementsPage());
    testEnd('the collection', const CollectionPage());
    testEnd('the sound credits', const CreditsPage());
    testEnd('the favourites without a banner', const FavoritesPage());
    testEnd('the parent dashboard', const ParentDashboardPage());
    testEnd('the page to remove ads', const RemoveAdsPage(), adsRemoved: false);
    testEnd('the search history', const SearchPage());
    testEnd('the settings', const SettingsPage());

    testEnd('the search results', const SearchPage(), prepare: (tester) async {
      await tester.enterText(find.byType(TextField), 'a');
      await tester.pump(const Duration(seconds: 1));
    });

    testEnd('the comparison', const ComparePage(), prepare: (tester) async {
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('compare_select'.tr()).first);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        // The pictures are not loaded in a test, so the name is tapped.
        await tester.tap(find
            .descendant(of: find.byType(GridView), matching: find.byType(Text))
            .at(i));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
      }
      expect(find.text('compare_select'.tr()), findsNothing);
    });

    group('with paintings,', () {
      late Directory folder;

      setUp(() {
        folder = Directory.systemTemp.createTempSync('paintings_');
        final picture =
            File(AnimalRepository.animals.first.imagePath).readAsBytesSync();
        for (var i = 0; i < 9; i++) {
          File('${folder.path}/paintings/painting_lion_${1766000000000 + i}.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(picture);
        }
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
                const MethodChannel('plugins.flutter.io/path_provider'),
                (_) async => folder.path);
      });
      tearDown(() => folder.deleteSync(recursive: true));

      testEnd('the gallery', const GalleryPage(), prepare: (tester) async {
        for (var i = 0; i < 40 && find.byType(GridView).evaluate().isEmpty; i++) {
          // Reads real files.
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 25)));
          await tester.pump();
        }
        expect(find.byType(GridView), findsOneWidget);
      });
    });

    testWidgets('the buttons under the result of a quiz', (tester) async {
      for (final screen in screens) {
        for (final bar in bars) {
          tester.view.padding =
              tester.view.viewPadding = FakeViewPadding(bottom: bar);
          final quiz = await QuizHarness.pump(tester,
              page: const QuizPage(), size: screen, adsRemoved: true);
          for (var i = 0; i < 5; i++) {
            final answer = find.text(quiz.question.correctAnswer);
            await tester.ensureVisible(answer);
            await tester.pump();
            await quiz.answer(right: true);
            await tester.pump(const Duration(seconds: 4));
            await tester.pump(const Duration(milliseconds: 400));
          }
          await tester.pump(const Duration(seconds: 1));
          final sheet = find.byType(BottomSheet);
          await scrollToEnd(tester, sheet);
          expect(find.text('finish'.tr()), findsOneWidget);
          expect(lowestEdge(sheet), lessThanOrEqualTo(screen.height - bar),
              reason: '$screen with a bar of $bar');
          await quiz.close();
        }
      }
    });
  });

  group('the banner at the bottom', () {
    const pages = {'favourites': FavoritesPage(), 'quiz start': QuizStartPage()};

    for (final MapEntry(key: name, value: page) in pages.entries) {
      testWidgets('of the $name page is above the bar and away from the buttons',
          (tester) async {
        installBanners();
        await everywhere(tester, page, adsRemoved: false, (limit, where) async {
          final ad = tester.getRect(find.byType(AdWidget));
          expect(ad.size, const Size(320, 50));
          expect(ad.bottom, lessThanOrEqualTo(limit), reason: where);

          // A list can stop anywhere, with a card right at its lower edge.
          final list = find
              .descendant(
                  of: find.byWidget(page), matching: find.byType(Scrollable))
              .first;
          expect(ad.top - tester.getRect(list).bottom, greaterThanOrEqualTo(16),
              reason: where);

          await scrollToEnd(tester, find.byWidget(page));
          expect(lowestEdge(list), lessThanOrEqualTo(ad.top - 16), reason: where);
        });
      });

      testWidgets('of the $name page takes no room once ads are removed',
          (tester) async {
        await everywhere(tester, page, (limit, where) async {
          expect(find.byType(AdWidget), findsNothing);
          final list = find
              .descendant(
                  of: find.byWidget(page), matching: find.byType(Scrollable))
              .first;
          expect(tester.getRect(list).bottom, limit, reason: where);
        });
      });
    }
  });
}
