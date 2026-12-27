import 'dart:async';

import 'package:animal_sounds_flutter/services/sound_player.dart';
import 'package:animal_sounds_flutter/services/sound_stopper.dart';
import 'package:animal_sounds_flutter/utils/shared_preferences/sp_manager.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fakes.dart';

const lion = 'assets/animal_sounds/lion.mp3';
const cat = 'assets/animal_sounds/cat.mp3';

void main() {
  late FakeAudio audio;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    audio = FakeAudio.install();
  });

  SoundPlayer makePlayer([ValueChanged<bool>? onChanged]) {
    final player = SoundPlayer(onPlayingChanged: onChanged);
    addTearDown(player.dispose);
    return player;
  }

  testWidgets('plays at the volume chosen in Settings', (tester) async {
    final player = makePlayer();
    expect(await player.play(lion), isTrue);
    expect(audio.playing, ['lion.mp3']);
    expect(audio.volume, 1.0);

    await SPManager.setAnimalSoundLevel(0.3);
    expect(await player.play(cat), isTrue);
    expect(audio.playing, ['cat.mp3']);
    expect(audio.volume, 0.3);
    player.dispose();
  });

  testWidgets('tells when the sound starts and ends', (tester) async {
    final changes = <bool>[];
    final player = makePlayer(changes.add);
    await player.play(lion);
    expect(player.isPlaying, isTrue);
    audio.finish();
    await tester.pump();
    expect(player.isPlaying, isFalse);
    expect(changes, [true, false]);
    player.dispose();
  });

  testWidgets('a sound the device cannot play ends quietly', (tester) async {
    final player = makePlayer();
    await player.play(lion);
    audio.fail();
    await tester.pump();
    expect(player.isPlaying, isFalse);
    expect(tester.takeException(), isNull);
    player.dispose();
  });

  testWidgets('stop cancels a sound that is still loading', (tester) async {
    final player = makePlayer();
    final slow = audio.slowLoad = Completer<void>();
    final started = player.play(lion);
    await tester.pump();
    await player.stop();
    slow.complete();
    expect(await started, isFalse);
    expect(audio.started, isEmpty);
    expect(player.isPlaying, isFalse);
  });

  testWidgets('leaving the page while a sound loads keeps it silent',
      (tester) async {
    final player = makePlayer();
    final slow = audio.slowLoad = Completer<void>();
    final started = player.play(lion);
    await tester.pump();
    player.dispose();
    slow.complete();
    expect(await started, isFalse);
    expect(audio.started, isEmpty);
  });

  testWidgets('the newest sound wins, however slow the older one loads',
      (tester) async {
    final player = makePlayer();
    final slow = audio.slowLoad = Completer<void>();
    final first = player.play(lion);
    await tester.pump();
    audio.slowLoad = null;
    expect(await player.play(cat), isTrue);
    slow.complete();
    expect(await first, isFalse);
    expect(audio.playing, ['cat.mp3']);
    expect(player.isPlaying, isTrue);
    player.dispose();
  });

  testWidgets('playToEnd waits for the end of the sound', (tester) async {
    final player = makePlayer();
    bool? ended;
    unawaited(player.playToEnd(lion).then((value) => ended = value));
    await tester.pump(const Duration(seconds: 3));
    expect(ended, isNull);
    audio.finish();
    await tester.pump();
    expect(ended, isTrue);
    player.dispose();
  });

  testWidgets('playToEnd stops a long sound after six seconds',
      (tester) async {
    final player = makePlayer();
    bool? ended;
    unawaited(player.playToEnd(lion).then((value) => ended = value));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 5900));
    expect(audio.playing, ['lion.mp3']);
    await tester.pump(const Duration(milliseconds: 200));
    expect(ended, isTrue);
    expect(audio.playing, isEmpty);
    player.dispose();
  });

  testWidgets('playToEnd gives up at once when stopped', (tester) async {
    final player = makePlayer();
    bool? ended;
    unawaited(player.playToEnd(lion).then((value) => ended = value));
    await tester.pump();
    await player.stop();
    await tester.pump();
    expect(ended, isFalse);
    // Only the timeout of the plugin itself may still be pending.
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('goes silent in the background and starts nothing there',
      (tester) async {
    final player = makePlayer();
    await player.play(lion);

    // The microphone permission dialog only makes the app inactive.
    changeAppState(tester, AppLifecycleState.inactive);
    await tester.pump();
    expect(audio.playing, ['lion.mp3']);

    changeAppState(tester, AppLifecycleState.paused);
    await tester.pump();
    expect(audio.playing, isEmpty);
    expect(player.isPlaying, isFalse);
    expect(await player.play(cat), isFalse);
    expect(audio.started, ['lion.mp3']);

    changeAppState(tester, AppLifecycleState.resumed);
    expect(await player.play(cat), isTrue);
    player.dispose();
  });

  testWidgets('a call ends the sound, and it does not go on afterwards',
      (tester) async {
    final player = makePlayer();
    await player.play(lion);
    bool? ended;
    unawaited(player.ended.then((value) => ended = value));
    audio.takeSoundAway();
    await tester.pump();
    expect(ended, isFalse);
    expect(player.isPlaying, isFalse);
    await tester.pump(const Duration(minutes: 5));
    expect(audio.playing, isEmpty);
    expect(audio.started, ['lion.mp3']);
    player.dispose();
  });

  testWidgets('nothing starts while the phone rings', (tester) async {
    final changes = <bool>[];
    final player = makePlayer(changes.add);
    audio.ringing = true;
    expect(await player.play(lion), isFalse);
    expect(audio.started, isEmpty);
    expect(player.isPlaying, isFalse);
    audio.ringing = false;
    await tester.pump(const Duration(minutes: 5));
    expect(audio.started, isEmpty);
    expect(changes, isEmpty);
    expect(await player.play(lion), isTrue);
    player.dispose();
  });

  testWidgets('a sound that takes the place of another keeps the sound',
      (tester) async {
    final player = makePlayer();
    await player.play(lion);
    // Android tells the older one that it has lost the sound to the newer.
    expect(await player.play(cat), isTrue);
    await tester.pump();
    expect(audio.playing, ['cat.mp3']);
    expect(player.isPlaying, isTrue);
    player.dispose();
  });

  testWidgets('of many quick taps the last one is heard', (tester) async {
    final player = makePlayer();
    final started = [for (var i = 0; i < 5; i++) player.play(lion)];
    started.add(player.play(cat));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(await Future.wait(started),
        [false, false, false, false, false, true]);
    expect(audio.playing, ['cat.mp3']);
    player.dispose();
  });

  testWidgets('stopAll reaches every sound until it is removed',
      (tester) async {
    final player = makePlayer();
    await player.play(lion);
    var stops = 0;
    void countStop() => stops++;
    SoundStopper.add(countStop);
    SoundStopper.stopAll();
    await tester.pump();
    expect(audio.playing, isEmpty);
    expect(stops, 1);

    SoundStopper.remove(countStop);
    SoundStopper.stopAll();
    expect(stops, 1);
  });
}
