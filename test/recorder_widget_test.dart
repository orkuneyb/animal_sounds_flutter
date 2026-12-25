import 'dart:async';

import 'package:animal_sounds_flutter/nature/fill_bar.dart';
import 'package:animal_sounds_flutter/widgets/voice_recorder_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fakes.dart';

/// The microphone must be off whenever the child is not recording.
void main() {
  const recorder = MethodChannel('com.devork.animalsounds/recorder');
  const paths = MethodChannel('plugins.flutter.io/path_provider');

  late FakeAudio audio;
  late int starts;
  late bool microphoneOn;

  /// When set, the microphone takes until this completes to open.
  Completer<void>? slowStart;

  /// When set, there is nothing usable to stop, as right after the start.
  late bool stopFails;

  /// When set, the permission dialog stays open until this completes.
  Completer<bool>? permission;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    audio = FakeAudio.install();
    starts = 0;
    microphoneOn = false;
    slowStart = null;
    stopFails = false;
    permission = null;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(paths, (_) async => 'C:/no-such-folder');
    messenger.setMockMethodCallHandler(recorder, (call) async {
      switch (call.method) {
        case 'hasPermission':
          return permission == null;
        case 'requestPermission':
          return permission!.future;
        case 'startRecording':
          starts++;
          await slowStart?.future;
          microphoneOn = true;
        case 'stopRecording':
          microphoneOn = false;
          if (stopFails) throw PlatformException(code: 'STOP_ERROR');
      }
      return true;
    });
  });

  Future<void> open(WidgetTester tester) => tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: VoiceRecorderWidget(
                animalSoundPath: 'assets/animal_sounds/lion.mp3',
                animalName: 'lion',
              ),
            ),
          ),
        ),
      );

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> record(WidgetTester tester) async {
    await tester.tap(find.text('start_recording'));
    await tester.pump();
    await tester.pump();
    expect(microphoneOn, isTrue);
    expect(find.text('stop_recording'), findsOneWidget);
  }

  testWidgets('a double tap opens the microphone once', (tester) async {
    await open(tester);
    final slow = slowStart = Completer<void>();
    await tester.tap(find.text('start_recording'));
    await tester.tap(find.text('start_recording'));
    await tester.pump();
    slow.complete();
    await tester.pump();
    await tester.pump();
    expect(starts, 1);
    expect(microphoneOn, isTrue);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('2s / 10s'), findsOneWidget, reason: 'one timer runs');
    await tester.tap(find.text('stop_recording'));
    await tester.pump();
    await tester.pump();
    expect(microphoneOn, isFalse);
    expect(find.text('compare_sounds'), findsOneWidget);

    await close(tester);
    expect(tester.takeException(), isNull);
  });

  // The letters of a test are squares, so only the widths of the screen count.
  for (final (width, sideBySide) in [(360.0, false), (800.0, true)]) {
    testWidgets(
        'the buttons under a recording are '
        '${sideBySide ? 'side by side' : 'below each other'} at $width px',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.reset);
      await open(tester);
      await record(tester);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('stop_recording'));
      await tester.pump();
      await tester.pump();

      final again = tester.getRect(find.widgetWithText(TextButton, 'record_again'));
      final delete = tester.getRect(find.widgetWithText(TextButton, 'delete'));
      for (final button in [again, delete]) {
        expect(button.left, greaterThanOrEqualTo(0));
        expect(button.right, lessThanOrEqualTo(width));
      }
      if (sideBySide) {
        expect(delete.top, again.top);
        expect(delete.left, greaterThanOrEqualTo(again.right + 16));
      } else {
        expect(delete.top, greaterThanOrEqualTo(again.bottom));
        expect(delete.center.dx, closeTo(again.center.dx, 0.5));
      }
      await close(tester);
    });
  }

  testWidgets('closing the sheet turns the microphone off', (tester) async {
    await open(tester);
    await record(tester);
    await close(tester);
    expect(microphoneOn, isFalse);
    await tester.pump(const Duration(seconds: 12));
    expect(tester.takeException(), isNull);
  });

  testWidgets('closing the sheet while the microphone opens turns it off',
      (tester) async {
    await open(tester);
    final slow = slowStart = Completer<void>();
    await tester.tap(find.text('start_recording'));
    await tester.pump();
    await close(tester);
    slow.complete();
    await tester.pump();
    await tester.pump();
    expect(starts, 1);
    expect(microphoneOn, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('allowing the microphone after closing does not record',
      (tester) async {
    await open(tester);
    final answer = permission = Completer<bool>();
    await tester.tap(find.text('start_recording'));
    await tester.pump();
    await close(tester);
    answer.complete(true);
    await tester.pump();
    await tester.pump();
    expect(starts, 0);
  });

  testWidgets('the permission dialog does not stop the recording it is for',
      (tester) async {
    await open(tester);
    final answer = permission = Completer<bool>();
    await tester.tap(find.text('start_recording'));
    await tester.pump();
    changeAppState(tester, AppLifecycleState.inactive);
    answer.complete(true);
    await tester.pump();
    await tester.pump();
    changeAppState(tester, AppLifecycleState.resumed);
    await tester.pump();
    expect(microphoneOn, isTrue);
    await close(tester);
  });

  testWidgets('leaving the app ends the recording and keeps it',
      (tester) async {
    await open(tester);
    await record(tester);
    changeAppState(tester, AppLifecycleState.paused);
    await tester.pump();
    await tester.pump();
    expect(microphoneOn, isFalse);
    changeAppState(tester, AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('compare_sounds'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a recording that failed offers nothing to play', (tester) async {
    await open(tester);
    await record(tester);
    stopFails = true;
    await tester.tap(find.text('stop_recording'));
    await tester.pump();
    await tester.pump();
    expect(find.text('compare_sounds'), findsNothing);
    expect(find.text('start_recording'), findsOneWidget);

    // The child can try again at once.
    stopFails = false;
    await record(tester);
    await tester.tap(find.text('stop_recording'));
    await tester.pump();
    await tester.pump();
    expect(find.text('compare_sounds'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the animal and the child never sound at once', (tester) async {
    await open(tester);
    await record(tester);
    await tester.tap(find.text('stop_recording'));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('animal_sound'));
    await tester.pump();
    await tester.pump();
    expect(audio.playing, ['lion.mp3']);

    await tester.tap(find.text('your_voice'));
    await tester.pump();
    await tester.pump();
    expect(audio.playing, hasLength(1));
    expect(audio.playing.single, startsWith('voice_recording_'));

    // Starting over silences it.
    await tester.tap(find.text('record_again'));
    await tester.pump();
    await tester.pump();
    expect(audio.playing, isEmpty);
    expect(find.text('start_recording'), findsOneWidget);
    await close(tester);
  });

  testWidgets('without the microphone the child is told, and can try again',
      (tester) async {
    await open(tester);
    final answer = permission = Completer<bool>();
    await tester.tap(find.text('start_recording'));
    await tester.pump();
    answer.complete(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('mic_permission_denied'), findsOneWidget);
    // Not at the bottom of the page: the sheet of the recorder covers that.
    expect(find.byType(SnackBar), findsNothing);
    expect(starts, 0);

    permission = null;
    await record(tester);
    await tester.tap(find.text('stop_recording'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('record_again'));
    await tester.pump();
    await tester.pump();
    expect(find.text('mic_permission_denied'), findsNothing,
        reason: 'it was allowed in the meantime');
    expect(find.text('you_try_description'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a recording ends by itself after ten seconds', (tester) async {
    await open(tester);
    await record(tester);
    for (var second = 1; second < 10; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('9s / 10s'), findsOneWidget);
    expect(tester.widget<FillBar>(find.byType(FillBar)).value,
        closeTo(.9, .001));
    expect(microphoneOn, isTrue);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump();
    expect(microphoneOn, isFalse);
    expect(find.text('compare_sounds'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a second tap ends the sound, and so does deleting',
      (tester) async {
    await open(tester);
    await record(tester);
    await tester.tap(find.text('stop_recording'));
    await tester.pump();
    await tester.pump();
    for (final voice in ['animal_sound', 'your_voice']) {
      await tester.tap(find.text(voice));
      await tester.pump();
      await tester.pump();
      expect(audio.playing, hasLength(1), reason: voice);
      await tester.tap(find.text(voice));
      await tester.pump();
      await tester.pump();
      expect(audio.playing, isEmpty, reason: voice);
    }
    await tester.tap(find.text('your_voice'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('delete'));
    await tester.pump();
    await tester.pump();
    expect(audio.playing, isEmpty);
    expect(find.text('start_recording'), findsOneWidget);
    await close(tester);
  });
}
