import 'package:animal_sounds_flutter/front/animal_card.dart';
import 'package:animal_sounds_flutter/front/filled_animal.dart';
import 'package:animal_sounds_flutter/front/hand_hint.dart';
import 'package:animal_sounds_flutter/front/round_card.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/nature/question.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/pages/animals_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/settings_provider.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/stage/animal_photo.dart';
import 'package:animal_sounds_flutter/widgets/animal_picture.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fakes.dart';
import 'fakes/fake_ad_breaks.dart';
import 'layout_harness.dart';

/// The first page: a tap makes an animal call and does nothing else.
void main() {
  setUpAll(loadAppFonts);

  late FakeAudio audio;
  late FakeAdBreaks breaks;
  setUp(() {
    audio = FakeAudio.install();
    breaks = FakeAdBreaks(hold: true);
  });

  const known = {'reminder_offer_shown': true, AnimalsPage.handSeenKey: true};

  Future<void> open(WidgetTester tester,
          {Map<String, Object> saved = known, String language = 'tr-TR'}) =>
      pumpPage(tester, const AnimalsPage(),
          language: language,
          width: 360,
          height: 720,
          saved: saved,
          breaks: breaks);

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  Animal named(String name) =>
      AnimalRepository.animals.firstWhere((animal) => animal.name == name);
  Finder card(String name) => find.byKey(ValueKey(named(name).index));
  final door = find.byType(AnimalPhoto);

  Future<void> tap(WidgetTester tester, String name) async {
    // The lower half: the button to the stage lies in a corner above.
    final place = tester.getRect(card(name));
    await tester.tapAt(place.center + Offset(0, place.height * .2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
  }

  /// The sound and the name are over.
  Future<void> hearOut(WidgetTester tester) async {
    audio.finish();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pump(const Duration(seconds: 4));
  }

  T read<T>(WidgetTester tester) =>
      tester.element(find.byType(AnimalsPage)).read<T>();

  testWidgets('the best known animals come first, and none is missing',
      (tester) async {
    await open(tester);
    expect(
        tester
            .widgetList<AnimalCard>(find.byType(AnimalCard))
            .take(4)
            .map((card) => card.animal.name),
        ['dog', 'cat', 'cow', 'lion']);
    expect(AnimalRepository.familiarFirst.toSet(),
        AnimalRepository.animals.toSet());
    expect(AnimalRepository.familiarFirst, hasLength(153));
    // What is saved is the place in this list.
    expect(AnimalRepository.animals.first.name, 'lion');
    await close(tester);
  });

  testWidgets('a tap plays the sound and changes no page', (tester) async {
    await open(tester);
    await tap(tester, 'dog');
    expect(audio.playing, ['dog.mp3']);
    expect(find.byType(AnimalsPage).hitTestable(), findsOneWidget);
    expect(breaks.sounds, [named('dog').index]);
    await close(tester);
  });

  testWidgets('the same card begins again, another one takes over',
      (tester) async {
    await open(tester);
    await tap(tester, 'dog');
    await tap(tester, 'dog');
    expect(audio.started, ['dog.mp3', 'dog.mp3']);
    await tap(tester, 'cat');
    expect(audio.playing, ['cat.mp3']);
    await close(tester);
  });

  testWidgets('a tap into a call is the same listen', (tester) async {
    await open(tester);
    for (var i = 0; i < 5; i++) {
      await tap(tester, 'dog');
    }
    await tester.pump(const Duration(milliseconds: 50));
    expect(read<UsageStatsProvider>(tester).soundsListened, 1);
    expect(read<DiscoveryProvider>(tester).isFound(named('dog').index), isTrue);
    await hearOut(tester);
    await tap(tester, 'dog');
    await tester.pump(const Duration(milliseconds: 50));
    expect(read<UsageStatsProvider>(tester).soundsListened, 2);
    await close(tester);
  });

  testWidgets('scrolling plays nothing', (tester) async {
    await open(tester);
    await tester.drag(card('dog'), const Offset(0, -300));
    await tester.pump(const Duration(seconds: 1));
    await tester.fling(find.byType(GridView), const Offset(0, 400), 1500);
    await tester.pump(const Duration(seconds: 2));
    expect(audio.started, isEmpty);
    await close(tester);
  });

  group('the name', () {
    testWidgets('is said after the sound', (tester) async {
      await open(tester);
      await tap(tester, 'dog');
      expect(audio.spoken, isEmpty);
      await hearOut(tester);
      expect(audio.spoken, ['Köpek']);
      expect(audio.spokenIn, ['tr']);
      await close(tester);
    });

    testWidgets('is said on a phone without any room, too', (tester) async {
      audio.noRoom = true;
      await open(tester);
      await tap(tester, 'dog');
      expect(audio.playing, ['dog.mp3']);
      expect(audio.fromMemory, ['dog.mp3']);
      await hearOut(tester);
      expect(audio.spoken, ['Köpek']);
      await close(tester);
    });

    testWidgets('is not said when another animal is tapped', (tester) async {
      await open(tester);
      await tap(tester, 'dog');
      await tap(tester, 'cat');
      await hearOut(tester);
      expect(audio.spoken, ['Kedi']);
      await close(tester);
    });

    testWidgets('is not said when a call cut the sound short', (tester) async {
      await open(tester);
      await tap(tester, 'dog');
      audio.takeSoundAway();
      await tester.pump(const Duration(minutes: 5));
      expect(audio.started, hasLength(1));
      expect(audio.playing, isEmpty);
      expect(audio.spoken, isEmpty);
      await close(tester);
    });

    testWidgets('can be switched off', (tester) async {
      await open(tester, saved: {...known, 'read_animal_names': false});
      expect(read<SettingsProvider>(tester).readNames, isFalse);
      await tap(tester, 'dog');
      await hearOut(tester);
      expect(audio.spoken, isEmpty);
      await close(tester);
    });
  });

  group('the button to the stage', () {
    testWidgets('stands on the card that was tapped, large enough for a child',
        (tester) async {
      await open(tester);
      expect(door, findsNothing);
      await tap(tester, 'dog');
      await tester.pump(const Duration(seconds: 1));
      expect(door, findsOneWidget);
      final button = tester.getRect(
          find.ancestor(of: door, matching: find.byType(TouchFrame)).first);
      expect(button.shortestSide, greaterThanOrEqualTo(64));
      expect(tester.getRect(card('dog')).overlaps(button), isTrue);
      expect(button.overlaps(tester.getRect(find.text('Köpek'))), isFalse,
          reason: 'the name can be read');
      await close(tester);
    });

    testWidgets('does not answer a finger that drums on the card',
        (tester) async {
      await open(tester);
      final corner =
          tester.getRect(card('dog')).topRight + const Offset(-30, 30);
      for (var i = 0; i < 12; i++) {
        await tester.tapAt(corner);
        await tester.pump(const Duration(milliseconds: 700));
      }
      expect(audio.started, hasLength(12));
      expect(find.byType(StagePage), findsNothing);
      await close(tester);
    });

    testWidgets('never comes up under the finger that called the animal',
        (tester) async {
      // The same place of the card, tapped slowly: sound and name are over.
      for (final (x, y) in const [
        (.1, .1), (.3, .1), (.5, .1), (.7, .1), (.9, .1), (.9, .5), (.1, .9), //
      ]) {
        await open(tester);
        final place = tester.getRect(card('dog'));
        audio.started.clear();
        for (var again = 0; again < 4; again++) {
          await tester.tapAt(
              place.topLeft + Offset(place.width * x, place.height * y));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 20));
          await hearOut(tester);
        }
        expect(audio.started, hasLength(4), reason: '$x, $y');
        expect(find.byType(StagePage), findsNothing, reason: '$x, $y');
        await close(tester);
      }
    });

    testWidgets('opens it after a moment, silences the page and is a break',
        (tester) async {
      await open(tester);
      await tap(tester, 'dog');
      await tester.pump(AnimalsPage.drumming);
      await tester.tap(door);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final stage = tester.widget<StagePage>(find.byType(StagePage));
      expect(stage.animal.name, 'dog');
      expect(breaks.offered, 0);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(breaks.offered, 1);
      await close(tester);
    });
  });

  testWidgets('a group shows its animals only', (tester) async {
    await open(tester);
    await tester.tap(find.byWidgetPredicate((widget) =>
        widget is Pressable && widget.semanticLabel == 'group_farm'.tr()));
    await tester.pump();
    final shown = tester.widgetList<AnimalCard>(find.byType(AnimalCard));
    expect(shown.map((card) => card.animal.group.name).toSet(), {'farm'});
    await close(tester);
  });

  group('the hand', () {
    testWidgets('shows once what to do and goes with the first tap',
        (tester) async {
      await open(tester, saved: {'reminder_offer_shown': true});
      expect(find.byType(HandHint), findsOneWidget);
      // It takes no touch itself.
      await tester.tapAt(tester.getCenter(find.byType(HandHint)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(audio.playing, ['dog.mp3']);
      expect(find.byType(HandHint), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AnimalsPage.handSeenKey), isTrue);
      await close(tester);
      await open(tester);
      expect(find.byType(HandHint), findsNothing);
      await close(tester);
    });

    testWidgets('waits while the parents are asked something', (tester) async {
      await open(tester, saved: {'reminder_offer_shown': true});
      askOnPaper(tester.element(find.byType(AnimalsPage)),
          title: 'a', text: 'b', no: 'c', yes: 'd');
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(HandHint), findsNothing);
      await tester.tap(find.text('c'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(HandHint), findsOneWidget);
      await close(tester);
    });
  });

  testWidgets('with reduced motion the animal stays as it is', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(tester);
    final picture = find.descendant(
        of: find.descendant(
            of: card('dog'), matching: find.byType(FilledAnimal)),
        matching: find.byType(AnimalPicture));
    final before = tester.getRect(picture);
    await tap(tester, 'dog');
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.getRect(picture), before);
    }
    await close(tester);
  });

  group('the end of a round', () {
    final end = find.byType(RoundCard);

    Future<void> hearAll(WidgetTester tester) async {
      await tap(tester, 'dog');
      await tap(tester, 'cat');
      await hearOut(tester);
    }

    /// The round is over, and its end has just come up.
    Future<void> openEnd(WidgetTester tester, {bool ad = false}) async {
      breaks
        ..over = true
        ..waiting = ad;
      await open(tester);
      await hearAll(tester);
      await tester.pump(AnimalsPage.quiet);
      await tester.pump();
      expect(end, findsOneWidget);
    }

    Future<void> wait(WidgetTester tester, int tenths) async {
      for (var i = 0; i < tenths; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('comes after the sound, the name and a second without a touch',
        (tester) async {
      breaks.over = true;
      await open(tester);
      await tap(tester, 'dog');
      await tester.pump(const Duration(seconds: 3));
      expect(breaks.roundsAsked, 0, reason: 'the sound still plays');
      audio.finish();
      await tester.pump();
      await tester.pump(const Duration(seconds: 3, milliseconds: 900));
      expect(breaks.roundsAsked, 0, reason: 'the name is said');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 900));
      expect(end, findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));
      expect(end, findsOneWidget);
      expect(breaks.roundsEnded, 1);
      await close(tester);
    });

    testWidgets('waits for a finger that scrolls or rests', (tester) async {
      breaks.over = true;
      await open(tester);
      await hearAll(tester);
      for (var i = 0; i < 6; i++) {
        await tester.drag(find.byType(GridView), const Offset(0, -20));
        await tester.pump(const Duration(milliseconds: 800));
      }
      expect(breaks.roundsAsked, 0);
      final finger =
          await tester.startGesture(tester.getCenter(find.byType(GridView)));
      await tester.pump(const Duration(seconds: 5));
      expect(breaks.roundsAsked, 0);
      await finger.cancel();
      await tester.pump(const Duration(milliseconds: 990));
      expect(breaks.roundsAsked, 0);
      await tester.pump(const Duration(milliseconds: 20));
      expect(breaks.roundsAsked, 1);
      await close(tester);
    });

    testWidgets('comes without an ad as well, and goes by itself',
        (tester) async {
      await openEnd(tester);
      await wait(tester, 38);
      expect(end, findsOneWidget);
      await wait(tester, 6);
      expect(end, findsNothing);
      expect(breaks.offered, 0);
      await close(tester);
    });

    testWidgets('takes no touch in its first second, then a touch ends it',
        (tester) async {
      await openEnd(tester);
      await wait(tester, 8);
      await tester.tapAt(const Offset(180, 300));
      await wait(tester, 10);
      expect(end, findsOneWidget, reason: 'the touch came too early');
      final started = audio.started.length;
      await tester.tapAt(const Offset(180, 300));
      await wait(tester, 4);
      expect(end, findsNothing);
      expect(audio.started, hasLength(started), reason: 'it meant the end');
      await close(tester);
    });

    testWidgets('is seen for a second and a half at least', (tester) async {
      await openEnd(tester);
      await wait(tester, 11);
      await tester.tapAt(const Offset(180, 300));
      await wait(tester, 2);
      expect(end, findsOneWidget);
      await wait(tester, 5);
      expect(end, findsNothing);
      await close(tester);
    });

    testWidgets('an ad comes behind it, but never under a finger',
        (tester) async {
      await openEnd(tester, ad: true);
      await wait(tester, 13);
      expect(breaks.offered, 0);
      await tester.tapAt(const Offset(180, 300));
      await wait(tester, 6);
      expect(breaks.offered, 0, reason: 'the finger has just gone');
      await wait(tester, 3);
      expect(breaks.offered, 1);
      expect(end, findsOneWidget, reason: 'it stays below the ad');
      breaks.close();
      await wait(tester, 4);
      expect(end, findsNothing);
      await close(tester);
    });

    testWidgets('has no ad for a finger that never rests', (tester) async {
      await openEnd(tester, ad: true);
      for (var i = 0; i < 10; i++) {
        await tester.tapAt(const Offset(180, 300));
        await wait(tester, 5);
      }
      expect(breaks.offered, 0);
      expect(end, findsNothing);
      await close(tester);
    });

    testWidgets('shows what was heard, says one word and goes back to the '
        'same place', (tester) async {
      breaks.over = true;
      await open(tester);
      await tester.drag(find.byType(GridView), const Offset(0, -150));
      await tester.pump(const Duration(seconds: 1));
      final before = tester.getRect(card('lion'));
      await tap(tester, 'cow');
      await tap(tester, 'lion');
      await hearOut(tester);
      await tester.pump(AnimalsPage.quiet);
      await wait(tester, 3);
      expect(
          tester.widget<RoundCard>(end).heard.map((animal) => animal.name),
          ['lion', 'cow']);
      expect(audio.spoken.last, 'Harika!');
      breaks.over = false;
      await wait(tester, 44);
      expect(end, findsNothing);
      expect(tester.getRect(card('lion')), before);
      await tap(tester, 'lion');
      expect(audio.playing, ['lion.mp3']);
      await close(tester);
    });

    testWidgets('says nothing when names are not said', (tester) async {
      breaks.over = true;
      await open(tester, saved: {...known, 'read_animal_names': false});
      await tap(tester, 'dog');
      audio.finish();
      await tester.pump();
      await tester.pump(AnimalsPage.quiet);
      await wait(tester, 3);
      expect(end, findsOneWidget);
      expect(audio.spoken, isEmpty);
      await close(tester);
    });

    testWidgets('does not lock the app when the ad never comes',
        (tester) async {
      await openEnd(tester, ad: true);
      await wait(tester, 20);
      expect(breaks.offered, 1);
      await wait(tester, 75);
      expect(end, findsNothing);
      await close(tester);
    });

    testWidgets('has no ad when the app was left meanwhile', (tester) async {
      await openEnd(tester, ad: true);
      changeAppState(tester, AppLifecycleState.paused);
      await wait(tester, 20);
      changeAppState(tester, AppLifecycleState.resumed);
      await wait(tester, 5);
      expect(breaks.offered, 0);
      expect(end, findsNothing);
      await close(tester);
    });
  });
}
