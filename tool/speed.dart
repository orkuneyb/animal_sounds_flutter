import 'dart:async';
import 'dart:convert';
import 'dart:ui' show FramePhase, FrameTiming, PointerDeviceKind;

import 'package:animal_sounds_flutter/main.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/sound_library.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Measures how evenly the pages of the app run on a device:
///
///     flutter build apk --release -t tool/speed.dart
///
/// The app walks through its pages by itself, with a finger made of pointer
/// events, and writes one SPEED line for each to the log. The list of animals
/// is the page to compare with: a plain list of pictures. Nothing is sent to
/// Firebase.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  await EasyLocalization.ensureInitialized();
  await SoundLibrary.load();
  final prefs = await SharedPreferences.getInstance();
  // No question to the parents in the way.
  await prefs.setBool('reminder_offer_shown', true);
  // The finger moves by itself: no ad may ever lie under it.
  await prefs.setBool('ads_removed', true);
  // One home whose animals are all found.
  await prefs.setString(
      'animal_discoveries',
      jsonEncode({
        for (final animal in animalsOf(AnimalHome.ice))
          '${animal.index}': {'animalId': animal.index, 'soundListened': true},
      }));
  WidgetsBinding.instance.addTimingsCallback(_timings.addAll);
  runApp(EasyLocalization(
    supportedLocales: const [Locale('tr', 'TR')],
    path: 'assets/translations',
    child: const MyApp(),
  ));
  unawaited(_run());
}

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
    String name, Widget? page, Future<void> Function() act) async {
  _navigator.popUntil((route) => route.isFirst);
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
  if (frames.length < 2) return debugPrint('SPEED $name: no frames');
  int end(FrameTiming frame) =>
      frame.timestampInMicroseconds(FramePhase.rasterFinish);
  String middle(Duration Function(FrameTiming) of) {
    final sorted = [for (final f in frames) of(f).inMicroseconds]..sort();
    return (sorted[sorted.length ~/ 2] / 1000).toStringAsFixed(1);
  }

  // A list that came to rest draws nothing until the next swipe.
  final gaps = [
    for (var i = 1; i < frames.length; i++) end(frames[i]) - end(frames[i - 1]),
  ].where((gap) => gap < 250000).toList();
  final seconds = gaps.fold(0, (sum, gap) => sum + gap) / 1e6;
  debugPrint('SPEED $name: ${(gaps.length / seconds).toStringAsFixed(1)}'
      ' frames a second, dart ${middle((f) => f.buildDuration)} ms,'
      ' drawing ${middle((f) => f.rasterDuration)} ms,'
      ' ${frames.length - 1 - gaps.length} rests');
}

Future<void> _run() async {
  await _wait(6);
  final lion = AnimalRepository.animals.firstWhere((a) => a.name == 'lion');
  Future<void> swipe() async {
    for (var i = 0; i < 6; i++) {
      await _drag(const Offset(.75, .55), const Offset(.30, .55));
      await _wait(1);
    }
  }

  for (var round = 1; round <= 3; round++) {
    await _measure('$round list', const AnimalListPage(), () async {
      for (var i = 0; i < 6; i++) {
        await _drag(const Offset(.5, .75), const Offset(.5, .25));
        await _wait(1);
      }
    });
    // A page of the album after the other, each with new stickers.
    await _measure('$round album', const AlbumPage(start: 5), swipe);
    await _measure('$round map', null, () => _wait(6));
    await _measure('$round map turning', null, swipe);
    await _measure('$round map on its own', const MapPage(start: 5), swipe);
    await _measure('$round home hiding',
        const AnimalHomePage(AnimalHome.jungle), () => _wait(6));
    await _measure('$round home walking',
        const AnimalHomePage(AnimalHome.forest), swipe);
    await _measure('$round home found', const AnimalHomePage(AnimalHome.ice),
        () => _wait(6));
    await _measure(
        '$round stage', StagePage(animal: lion), () => _wait(6));
  }
  debugPrint('SPEED done');
}
