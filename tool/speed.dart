import 'dart:async';
import 'dart:convert';
import 'dart:io' show ProcessInfo;
import 'dart:math' show max;
import 'dart:ui' show FramePhase, FrameTiming, PointerDeviceKind;

import 'package:animal_sounds_flutter/main.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/coloring_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/paint_choice_page.dart';
import 'package:animal_sounds_flutter/pages/paint_page.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/sound_library.dart';
import 'package:animal_sounds_flutter/utils/picture_cache.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
// Part of the plugin itself; only needed to keep it away from the phone.
// ignore: depend_on_referenced_packages
import 'package:flutter_local_notifications_platform_interface/flutter_local_notifications_platform_interface.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Measures how evenly the pages of the app run on a device:
///
///     flutter build apk --profile -t tool/speed.dart
///
/// The app walks through its pages by itself, with a finger made of pointer
/// events, and writes one SPEED line for each to the log. The list of animals
/// is the page to compare with: a plain list of pictures. Nothing is sent to
/// Firebase, no ad is asked for, and nothing is saved: the records and the
/// reminders of a child who plays on the same phone stay as they are
/// (`test/speed_tool_test.dart`).
///
/// It walks three rounds. With `--dart-define=minutes=10` it goes on for at
/// least so long, to see whether the phone grows slower or the memory larger.
/// With `--dart-define=caches=100,50,25` each round lets Flutter keep so many
/// megabytes of pictures, in turn, and says after each page how many it has.
Future<void> main() =>
    walk(rounds: const int.fromEnvironment('rounds', defaultValue: 3));

/// The walk itself, [rounds] times, with so many lines painted between the two
/// measurements of a painting.
Future<void> walk({required int rounds, int linesBetween = 60}) async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  limitPictureCache();
  // At its start the app cancels the reminders its records do not name.
  FlutterLocalNotificationsPlatform.instance = _NoReminders();
  // The saved records live in memory from here on, before anything reads them.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    // No question to the parents in the way.
    'reminder_offer_shown': true,
    // The finger moves by itself: no ad may ever lie under it.
    'ads_removed': true,
    'home_hand_seen': true,
    // One home whose animals are all found.
    'animal_discoveries': jsonEncode({
      for (final animal in animalsOf(AnimalHome.ice))
        '${animal.index}': {'animalId': animal.index, 'soundListened': true},
    }),
  });
  await EasyLocalization.ensureInitialized();
  await SoundLibrary.load();
  WidgetsBinding.instance.addTimingsCallback(_timings.addAll);
  runApp(EasyLocalization(
    supportedLocales: const [Locale('tr', 'TR')],
    path: 'assets/translations',
    child: const MyApp(),
  ));
  await _run(rounds, linesBetween);
}

/// Stands in for Android's reminders, so that none is set or cancelled.
class _NoReminders extends FlutterLocalNotificationsPlatform {}

final List<FrameTiming> _timings = [];
int _pointer = 900;

Future<void> _wait(num seconds) =>
    Future<void>.delayed(Duration(milliseconds: (seconds * 1000).round()));

NavigatorState get _navigator {
  NavigatorState? found;
  void visit(Element element) {
    if (found != null) return;
    if (element is StatefulElement && element.state is NavigatorState) {
      found = element.state as NavigatorState;
    } else {
      element.visitChildren(visit);
    }
  }

  WidgetsBinding.instance.rootElement!.visitChildren(visit);
  return found!;
}

/// A finger from [from] to [to], shares of the screen, a move every 8 ms.
Future<void> _drag(Offset from, Offset to, {int ms = 220}) async {
  final size = MediaQuery.sizeOf(_navigator.context);
  Offset at(double share) {
    final point = Offset.lerp(from, to, share.clamp(0, 1))!;
    return Offset(point.dx * size.width, point.dy * size.height);
  }

  final id = ++_pointer, clock = Stopwatch()..start();
  void send(PointerEvent event) =>
      GestureBinding.instance.handlePointerEvent(event);
  send(PointerDownEvent(pointer: id, position: at(0)));
  var last = at(0);
  while (clock.elapsedMilliseconds < ms) {
    await _wait(.008);
    final next = at(clock.elapsedMilliseconds / ms);
    send(PointerMoveEvent(
      pointer: id,
      position: next,
      delta: next - last,
      timeStamp: clock.elapsed,
      kind: PointerDeviceKind.touch,
    ));
    last = next;
  }
  send(PointerUpEvent(pointer: id, position: last, timeStamp: clock.elapsed));
}

Future<void> _measure(
    String name, Widget? page, Future<void> Function() act,
    {bool stay = false}) async {
  if (!stay) _navigator.popUntil((route) => route.isFirst);
  if (page != null) {
    unawaited(_navigator.push(PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => page,
      transitionDuration: Duration.zero,
    )));
  }
  await _wait(2);
  _timings.clear();
  await act();
  await _wait(1.2); // The timings come in groups, up to a second late.
  final frames = _timings.toList();
  if (frames.length < 9) return debugPrint('SPEED $name: no frames');
  // Half of the frames, nine of ten, 99 of 100 and all took at most so long.
  String spread(Duration Function(FrameTiming) of) {
    final sorted = [for (final f in frames) of(f).inMicroseconds]..sort();
    return [
      for (final share in [.5, .9, .99, 1.0])
        (sorted[((sorted.length - 1) * share).round()] / 1000)
            .toStringAsFixed(1),
    ].join('/');
  }

  int start(FrameTiming frame) =>
      frame.timestampInMicroseconds(FramePhase.vsyncStart);
  // A list that came to rest draws nothing until the next swipe.
  final gaps = [
    for (var i = 1; i < frames.length; i++)
      start(frames[i]) - start(frames[i - 1]),
  ].where((gap) => gap < 250000).toList();
  // A page that moves only now and then draws hardly anything.
  if (gaps.isEmpty) return debugPrint('SPEED $name: at rest');
  // The screen says what it can do (90 a second), a phone may still give the
  // app less (60): the usual gap tells what this page really got.
  final turn = ([...gaps]..sort())[gaps.length ~/ 2];
  final seconds = gaps.fold(0, (sum, gap) => sum + gap) / 1e6;
  final missed =
      gaps.fold(0, (sum, gap) => sum + max(0, (gap / turn).round() - 1));
  String late(Duration Function(FrameTiming) of, num limit) =>
      (100 * frames.where((f) => of(f).inMicroseconds > limit).length /
              frames.length)
          .toStringAsFixed(1);
  debugPrint('SPEED $name: ${frames.length} frames,'
      ' ${(gaps.length / seconds).toStringAsFixed(1)} of'
      ' ${(1e6 / turn).toStringAsFixed(0)} a second,'
      ' missed ${(100 * missed / (missed + gaps.length)).toStringAsFixed(1)}%,'
      ' build ${spread((f) => f.buildDuration)} ms,'
      ' raster ${spread((f) => f.rasterDuration)} ms,'
      ' too long build ${late((f) => f.buildDuration, turn)}%'
      ' raster ${late((f) => f.rasterDuration, turn)}%,'
      ' over 16.7 ms build ${late((f) => f.buildDuration, 16667)}%'
      ' raster ${late((f) => f.rasterDuration, 16667)}%,'
      ' ${frames.length - 1 - gaps.length} rests');
  if (const String.fromEnvironment('caches').isEmpty) return;
  final cache = PaintingBinding.instance.imageCache;
  debugPrint('SPEED $name: ${(cache.currentSizeBytes / (1 << 20)).round()} MB'
      ' in the cache, ${cache.currentSize} pictures,'
      ' ${cache.liveImageCount} in use, all'
      ' ${(ProcessInfo.currentRss / (1 << 20)).round()} MB');
}

/// Taps the right answer of the guessing game.
Future<void> _guess() async {
  final tiles = <Element>[];
  void visit(Element element) {
    if (element.widget is PaperTile) tiles.add(element);
    element.visitChildren(visit);
  }

  _navigator.context.visitChildElements(visit);
  final game = Provider.of<GameProvider>(_navigator.context, listen: false);
  final right = game.currentOptions.indexWhere(
      (animal) => animal.index == game.correctAnimal?.index);
  if (right < 0 || right >= tiles.length) return;
  final box = tiles[right].renderObject! as RenderBox;
  final size = MediaQuery.sizeOf(_navigator.context);
  final at = box.localToGlobal(box.size.center(Offset.zero));
  final share = Offset(at.dx / size.width, at.dy / size.height);
  await _drag(share, share, ms: 60);
}

Future<void> _run(int rounds, int linesBetween) async {
  await _wait(6);
  final lion = AnimalRepository.animals.firstWhere((a) => a.name == 'lion');
  Future<void> swipe() async {
    for (var i = 0; i < 6; i++) {
      await _drag(const Offset(.75, .55), const Offset(.30, .55));
      await _wait(1);
    }
  }

  const minutes = int.fromEnvironment('minutes');
  final clock = Stopwatch()..start();
  const caches = String.fromEnvironment('caches');
  final sizes = [
    for (final size in caches.split(','))
      if (size.isNotEmpty) int.parse(size),
  ];
  for (var round = 1; round <= rounds || clock.elapsed.inMinutes < minutes; round++) {
    if (sizes.isNotEmpty) {
      _navigator.popUntil((route) => route.isFirst);
      final size = sizes[(round - 1) % sizes.length];
      PaintingBinding.instance.imageCache
        ..clear()
        ..maximumSizeBytes = size << 20;
      debugPrint('SPEED round $round: a cache of $size MB');
      await _wait(3);
    }
    // The first page: all animals, scrolled through and tapped.
    await _measure('$round animals', null, () async {
      for (var i = 0; i < 6; i++) {
        await _drag(const Offset(.5, .75), const Offset(.5, .35));
        await _wait(1);
      }
    });
    await _measure('$round animals calling', null, () async {
      for (var i = 0; i < 6; i++) {
        final card = Offset(i.isEven ? .28 : .72, .55);
        await _drag(card, card, ms: 60);
        await _wait(1);
      }
    });
    await _measure('$round paintings', const PaintChoicePage(), () async {
      for (var i = 0; i < 6; i++) {
        await _drag(const Offset(.5, .75), const Offset(.5, .35));
        await _wait(1);
      }
    });
    // Lines over the mane only, or the painting would be finished; then a
    // long time of the same, and measured again: it must not get slower.
    Future<void> brush(int lines) async {
      for (var i = 0; i < lines; i++) {
        await _drag(Offset(.1, .34 + i % 6 * .015), Offset(.9, .38 + i % 6 * .015),
            ms: 500);
      }
    }

    await _measure('$round uncovering', PaintPage(animal: lion),
        () => brush(10));
    await brush(linesBetween);
    await _measure('$round uncovering for long', null, () => brush(10),
        stay: true);
    await _measure('$round list', const AnimalListPage(), () async {
      for (var i = 0; i < 6; i++) {
        await _drag(const Offset(.5, .75), const Offset(.5, .25));
        await _wait(1);
      }
    });
    // A page of the album after the other, each with new stickers.
    await _measure('$round album', const AlbumPage(start: 5), swipe);
    await _measure('$round map', const MapPage(), () => _wait(6));
    await _measure('$round map turning', const MapPage(), swipe);
    await _measure('$round map on its own', const MapPage(start: 5), swipe);
    await _measure('$round home hiding',
        const AnimalHomePage(AnimalHome.jungle), () => _wait(6));
    await _measure('$round home walking',
        const AnimalHomePage(AnimalHome.forest), swipe);
    await _measure('$round home found', const AnimalHomePage(AnimalHome.ice),
        () => _wait(6));
    await _measure(
        '$round stage', StagePage(animal: lion), () => _wait(6));
    await _measure('$round guessing', const SoundGuessGamePage(), () async {
      for (var i = 0; i < 3; i++) {
        await _wait(1);
        await _guess();
        await _wait(1.5);
      }
    });
    await _measure('$round colouring', ColoringPage(animal: lion),
        () => brush(10));
    await brush(linesBetween);
    await _measure('$round colouring for long', null, () => brush(10),
        stay: true);
  }
  // The first page again, to see how much memory it needs after all that.
  _navigator.popUntil((route) => route.isFirst);
  debugPrint('SPEED done');
}
