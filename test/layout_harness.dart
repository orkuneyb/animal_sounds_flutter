import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/nature/theme.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/coloring_provider.dart';
import 'package:animal_sounds_flutter/providers/daily_provider.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/providers/promo_provider.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/providers/rating_invite_provider.dart';
import 'package:animal_sounds_flutter/providers/settings_provider.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:animal_sounds_flutter/services/ad_breaks.dart';
import 'package:animal_sounds_flutter/services/purchase_service.dart';
import 'package:animal_sounds_flutter/utils/system_bars.dart';
import 'package:animal_sounds_flutter/widgets/in_one_language.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const languages = [
  'ar-SA', 'de-DE', 'en-US', 'es-ES', 'hi-IN', 'pt-BR', 'ru-RU', 'tr-TR', //
];

/// Phone widths from the smallest in use to a large one.
const phoneWidths = [320.0, 360.0, 411.0];
const textScales = [1.0, 1.3];

/// Loads the bundled Nunito, so texts are as wide as on a phone.
Future<void> loadAppFonts() async {
  GoogleFonts.config.allowRuntimeFetching = false;
  const weights = {
    'Regular': 'regular',
    'Medium': '500',
    'SemiBold': '600',
    'Bold': '700',
    'ExtraBold': '800',
    'Black': '900',
  };
  for (final MapEntry(key: name, value: weight) in weights.entries) {
    final bytes = File('assets/google_fonts/Nunito-$name.ttf').readAsBytesSync();
    await (FontLoader('Nunito_$weight')
          ..addFont(Future.value(ByteData.sublistView(bytes))))
        .load();
  }
}

/// Progress of a child who has used the app for a while: long numbers, a
/// streak, a full preview row.
Map<String, Object> get usedApp {
  final now = DateTime.now();
  final today =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  return {
    'daily_streak_data': jsonEncode({
      'currentStreak': 128,
      'longestStreak': 128,
      'totalDays': 128,
      'lastVisitDate': now.toIso8601String(),
      'todayCompleted': true,
    }),
    'daily_completed_days': jsonEncode([
      for (var ago = 0; ago < 128; ago++)
        DateTime(now.year, now.month, now.day - ago)
            .toIso8601String()
            .substring(0, 10),
    ]),
    'animal_discoveries': jsonEncode({
      for (var id = 0; id < 128; id++)
        '$id': {'animalId': id, 'soundListened': true, 'infoVisited': true},
    }),
    'favorites': jsonEncode([
      for (var id = 0; id < 20; id++)
        {'animalId': id, 'addedDate': now.toIso8601String()},
    ]),
    'stats_sounds_listened': 12345,
    'stats_quizzes_completed': 1234,
    'stats_app_opens': 1234,
    'stats_favorite_count': 128,
    'stats_quiz_scores': '[3,4]',
    'stats_animal_listen_counts': jsonEncode({
      for (var id = 0; id < 128; id++) '$id': 1200 + id,
    }),
    'stats_daily_activity': jsonEncode({today: 1234}),
    'search_history': [for (var i = 0; i < 10; i++) 'african wild dog $i'],
  };
}

/// Reads the texts from the project folder, without the asset bundle.
class _DiskLoader extends AssetLoader {
  const _DiskLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      jsonDecode(File('$path/${locale.languageCode}-${locale.countryCode}.json')
          .readAsStringSync()) as Map<String, dynamic>;
}

/// Reads the credits anew for every page: [rootBundle] would hand the next
/// test a future that belongs to the previous one.
class _AppBundle extends CachingAssetBundle {
  _AppBundle(this.credits);

  final String credits;

  @override
  Future<ByteData> load(String key) => key == 'assets/credits.json'
      ? SynchronousFuture(ByteData.sublistView(utf8.encode(credits)))
      : rootBundle.load(key);
}

/// Shows [page] on a phone [width] wide, in [language] with [textScale].
/// [saved] replaces the progress of [usedApp], [credits] the credits file.
/// [adsRemoved] is null as long as that is not known; [store] sells the removal.
/// [clock] tells the day, its animal, the week and the cards that come now and
/// then what time it is.
/// [breaks] notes the breaks for a full-screen ad, [observer] the pages.
/// With [allLanguages] the app can go on in another one, and keeps it.
/// [systemBar] is what the navigation bar of the system covers at the bottom.
Future<void> pumpPage(
  WidgetTester tester,
  Widget page, {
  required String language,
  required double width,
  double height = 720,
  double systemBar = 0,
  double textScale = 1.0,
  double devicePixelRatio = 2.0,
  bool? adsRemoved = true,
  PurchaseStore? store,
  Map<String, Object>? saved,
  String? credits,
  DateTime Function() clock = DateTime.now,
  AdBreaks? breaks,
  NavigatorObserver? observer,
  bool allLanguages = false,
}) async {
  tester.view.devicePixelRatio = devicePixelRatio;
  tester.view.physicalSize = Size(width, height) * devicePixelRatio;
  tester.view.padding = tester.view.viewPadding =
      FakeViewPadding(bottom: systemBar * devicePixelRatio);
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(
      {...saved ?? usedApp, 'ads_removed': ?adsRemoved});
  final prefs = await SharedPreferences.getInstance();
  await EasyLocalization.ensureInitialized();
  await tester.pumpWidget(
    EasyLocalization(
      key: UniqueKey(),
      supportedLocales: [
        // As in the app, English is the one for every other phone.
        if (allLanguages) const Locale('en', 'US'),
        for (final one in allLanguages ? languages : [language])
          if (!allLanguages || one != 'en-US')
            Locale(one.split('-').first, one.split('-').last),
      ],
      startLocale: allLanguages
          ? Locale(language.split('-').first, language.split('-').last)
          : null,
      path: 'assets/translations',
      assetLoader: const _DiskLoader(),
      saveLocale: allLanguages,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => FavoritesProvider()),
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
          ChangeNotifierProvider(create: (_) => UsageStatsProvider()),
          ChangeNotifierProvider(create: (_) => AchievementProvider()),
          ChangeNotifierProvider(
              create: (_) => ChallengeProvider(clock: clock)),
          ChangeNotifierProvider(create: (_) => ColoringProvider()),
          ChangeNotifierProvider(create: (_) => DailyProvider(clock: clock)),
          ChangeNotifierProvider(create: (_) => DiscoveryProvider()),
          ChangeNotifierProvider(create: (_) => GameProvider()),
          Provider(create: (_) => breaks ?? AdBreaks(clock: clock)),
          ChangeNotifierProvider(
              create: (_) => PurchaseProvider(prefs: prefs, store: store)),
          // The app creates it at the start, too: see wireProgress.
          ChangeNotifierProvider(
              lazy: false, create: (_) => RatingInviteProvider(clock: clock)),
          ChangeNotifierProvider(
              lazy: false, create: (_) => PromoProvider(clock: clock)),
        ],
        child: Builder(
          builder: (context) => MaterialApp(
            debugShowCheckedModeBanner: false,
            navigatorObservers: [?observer],
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            theme: natureTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: InOneLanguage(child: withSystemBars(context, child)),
            ),
            home: DefaultAssetBundle(
              bundle: _AppBundle(
                  credits ?? File('assets/credits.json').readAsStringSync()),
              child: page,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  // Raw keys are shorter than the texts and would make every layout fit.
  expect('settings'.tr(), isNot('settings'), reason: '$language not loaded');
  await tester.pump(const Duration(seconds: 2));
}

/// Scrolls through the page so that everything on it is laid out once.
Future<void> scrollThrough(WidgetTester tester) async {
  final page = find.byWidgetPredicate((widget) =>
      widget is Scrollable && widget.axis == Axis.vertical);
  if (page.evaluate().isEmpty) return;
  for (var i = 0; i < 4; i++) {
    await tester.drag(page.first, const Offset(0, -400), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 500));
  }
}

/// The words that are cut in two by the end of a line, each with a mark where
/// its next line begins.
Set<String> brokenWords(WidgetTester tester) {
  final broken = <String>{};
  for (final element in find.byType(RichText).evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    if (!paragraph.hasSize || paragraph.debugNeedsLayout) continue;
    final text = paragraph.text.toPlainText();
    // A line may end after a hyphen and after a slash.
    for (final word in RegExp(r'[^\s/-]+').allMatches(text)) {
      double? line;
      for (var at = word.start; at < word.end; at++) {
        final boxes = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: at, extentOffset: at + 1));
        if (boxes.isEmpty) continue;
        final middle = (boxes.first.top + boxes.first.bottom) / 2;
        if (line != null && middle > line + 6) {
          broken.add('${text.substring(word.start, at)}|'
              '${text.substring(at, word.end)}');
        }
        line = middle;
      }
    }
  }
  return broken;
}

/// Tests that nothing on [page] runs out of its box and that no word is cut in
/// two, in any language, on phones of 320 to 411 px, with normal and with
/// large text.
void testFits(
  String name,
  Widget Function() page, {
  Future<void> Function(WidgetTester tester)? prepare,
}) {
  for (final language in languages) {
    testWidgets('$name fits in $language', (tester) async {
      final problems = <String>{};
      for (final width in phoneWidths) {
        for (final scale in textScales) {
          final previous = FlutterError.onError;
          FlutterError.onError = (details) {
            final text = details.exceptionAsString();
            if (!text.contains('overflowed')) return previous?.call(details);
            problems.add('$width px, ${scale}x: ${text.split('\n').first}');
          };
          await pumpPage(tester, page(),
              language: language, width: width, textScale: scale);
          await prepare?.call(tester);
          void look() => problems.addAll([
                for (final word in brokenWords(tester))
                  '$width px, ${scale}x: $word',
              ]);
          look();
          await scrollThrough(tester);
          look();
          FlutterError.onError = previous;
        }
      }
      expect(problems, isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    });
  }
}
