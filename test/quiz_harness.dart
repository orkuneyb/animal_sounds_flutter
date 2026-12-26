import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/models/quiz_question.dart';
import 'package:animal_sounds_flutter/nature/theme.dart';
import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/providers/quiz_provider.dart';
import 'package:animal_sounds_flutter/repositories/quiz_repository.dart';
import 'package:animal_sounds_flutter/services/ad_breaks.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/widgets/after_rest.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// The codec the ad plugin talks to the native side with.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fakes.dart';
import 'layout_harness.dart' show loadAppFonts;

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Stands in for the native side of google_mobile_ads: loads rewarded ads at
/// once and lets a test play them step by step.
class FakeAds {
  FakeAds._();

  static final _channel = MethodChannel(
    'plugins.flutter.io/google_mobile_ads',
    StandardMethodCodec(AdMessageCodec()),
  );

  /// Set to false to leave the app without a rewarded ad.
  bool canLoad = true;

  /// Ids of the ads shown so far.
  final List<int> shown = [];

  static FakeAds install() {
    final ads = FakeAds._();
    _messenger.setMockMethodCallHandler(_channel, (call) async {
      switch (call.method) {
        case 'MobileAds#initialize':
          return InitializationStatus({});
        case 'loadRewardedAd':
          final id = (call.arguments as Map)['adId'] as int;
          if (ads.canLoad) Future.microtask(() => ads._send(id, 'onAdLoaded'));
        case 'showAdWithoutView':
          ads.shown.add((call.arguments as Map)['adId'] as int);
      }
      return null;
    });
    return ads;
  }

  Future<void> earnReward() => _send(shown.last, 'onRewardedAdUserEarnedReward',
      {'rewardItem': RewardItem(1, 'reward')});

  Future<void> close() => _send(shown.last, 'onAdDismissedFullScreenContent');

  Future<void> failToShow() => _send(
      shown.last, 'onFailedToShowFullScreenContent', {
        'error': AdError(1, 'test', 'no'),
      });

  Future<void> _send(int id, String event, [Map<String, Object>? more]) =>
      _messenger.handlePlatformMessage(
        _channel.name,
        _channel.codec.encodeMethodCall(
          MethodCall('onAdEvent', {'adId': id, 'eventName': event, ...?more}),
        ),
        (_) {},
      );
}

/// What is being read reaches its end, whoever reads it.
Future<void> finishSpeech() async {
  FakeAudio.current?.finishRecording();
  await _messenger.handlePlatformMessage(
    'flutter_tts',
    const StandardMethodCodec()
        .encodeMethodCall(const MethodCall('speak.onComplete')),
    (_) {},
  );
}

class _DiskLoader extends AssetLoader {
  const _DiskLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      jsonDecode(File('$path/${locale.languageCode}-${locale.countryCode}.json')
          .readAsStringSync()) as Map<String, dynamic>;
}

/// A quiz or its start page on a screen of [size], with the fonts of the app.
class QuizHarness {
  QuizHarness(this.tester, this.quiz, this.audio, this.ads);

  final WidgetTester tester;
  final QuizProvider quiz;
  final FakeAudio audio;
  final FakeAds ads;

  static Future<QuizHarness> pump(
    WidgetTester tester, {
    Widget page = const QuizPage(),
    Size size = const Size(411, 850),
    String language = 'en-US',
    double textScale = 1,
    bool adsRemoved = false,
    bool adCanLoad = true,
    AdBreaks? breaks,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    addTearDown(AdService().resetEntitlementForTesting);
    await loadAppFonts();
    final audio = FakeAudio.install();
    final ads = FakeAds.install()..canLoad = adCanLoad;

    SharedPreferences.setMockInitialValues({'ads_removed': adsRemoved});
    final prefs = await SharedPreferences.getInstance();
    await EasyLocalization.ensureInitialized();
    final quiz = QuizProvider();
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: [
          Locale(language.split('-').first, language.split('-').last),
        ],
        path: 'assets/translations',
        assetLoader: const _DiskLoader(),
        saveLocale: false,
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: quiz),
            Provider(create: (_) => breaks ?? AdBreaks()),
            ChangeNotifierProvider(create: (_) => PurchaseProvider(prefs: prefs)),
          ],
          child: Builder(
            builder: (context) => MaterialApp(
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              theme: natureTheme(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
              home: const Scaffold(body: Text('home')),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => page));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return QuizHarness(tester, quiz, audio, ads);
  }

  List<QuizQuestion> get questions =>
      (tester.state(find.byType(QuizPage)) as dynamic).questions
          as List<QuizQuestion>;

  /// Number of the question on the screen, starting at 0.
  int get index => [
        for (var i = 0; i < 5; i++)
          if (find
              .text('quiz_progress.question_progress'
                  .tr(namedArgs: {'current': '${i + 1}', 'total': '5'}))
              .evaluate()
              .isNotEmpty)
            i,
      ].single;

  QuizQuestion get question => questions[index];

  /// What was read aloud without the questions, which read themselves.
  List<String> get said {
    final asked = {for (final q in QuizRepository.allQuestions()) q.question};
    return [for (final text in audio.spoken) if (!asked.contains(text)) text];
  }

  /// Puts a question with a sound button on the screen.
  Future<void> showSoundQuestion() async {
    final page = find.byType(QuizPage);
    (tester.state(page) as dynamic).questions = QuizRepository.allQuestions()
        .where((q) => q.question == 'quiz_questions.which_animal_sound'.tr())
        .take(5)
        .toList();
    tester.element(page).markNeedsBuild();
    await tester.pump();
  }

  /// Taps the right or a wrong option of the question on the screen.
  Future<void> answer({required bool right}) async {
    // A new question takes no touch at once.
    await tester.pump(AfterRest.rest);
    await tester.pump();
    final option = question.options
        .firstWhere((o) => (o == question.correctAnswer) == right);
    await tester.tap(find.text(option));
    await tester.pump();
  }

  /// Answers every question from here on, the first [right] of them right.
  Future<void> finishQuiz({required int right}) async {
    for (var i = 0; i < 5; i++) {
      await answer(right: i < right);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pump(const Duration(seconds: 1));
  }

  /// Taps a button that came up by itself, once it takes a touch.
  Future<void> tapText(String text) async {
    await tester.pump(AfterRest.rest);
    await tester.pump();
    await tester.tap(find.text(text));
    await tester.pump();
  }

  /// Takes everything down, so no timer outlives the test.
  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }
}
