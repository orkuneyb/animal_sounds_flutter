import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
// Part of audioplayers itself; only needed to reset it between tests.
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:audioplayers_platform_interface/src/global_audioplayers_platform.dart';
// ignore: depend_on_referenced_packages
import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the native side of audioplayers and flutter_tts, so tests
/// can see which sounds play, how loud, and end them.
class FakeAudio {
  FakeAudio._();

  /// Every sound started, in order, by file name.
  final List<String> started = [];

  /// False for a device that cannot speak: nothing begins and nothing ends.
  bool voice = true;

  /// Texts handed to the speech engine, and how often it was stopped.
  final List<String> spoken = [];
  int speechStops = 0;

  /// The language each spoken text was read in.
  final List<String?> spokenIn = [];
  String? _language;

  final Map<String, _FakePlayer> _players = {};

  /// When set, sounds take until this completes to load.
  Completer<void>? slowLoad;

  /// File names of the sounds playing right now.
  List<String> get playing => [
        for (final player in _players.values)
          if (player.playing) player.fileName,
      ];

  /// Volume of the sound playing now.
  double get volume =>
      _players.values.singleWhere((player) => player.playing).volume;

  static TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  static FakeAudio install() {
    final audio = FakeAudio._();
    AudioLogger.logLevel = AudioLogLevel.none;
    AudioCache.instance = _FakeCache(audio);
    // The plugin starts once per platform object and keeps that future. One
    // left over from the previous test would never complete in this one.
    GlobalAudioplayersPlatformInterface.instance = GlobalAudioplayersPlatform();
    for (final name in const [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
    ]) {
      _messenger.setMockMethodCallHandler(
        MethodChannel(name),
        (_) async => null,
      );
    }
    _messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      audio._onPlayerCall,
    );
    _messenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (call) async {
        if (call.method == 'setLanguage') {
          audio._language = call.arguments as String;
        }
        if (call.method == 'speak') {
          audio.spokenIn.add(audio._language);
          final arguments = call.arguments;
          audio.spoken.add(arguments is Map
              ? arguments['text'] as String
              : arguments as String);
          if (audio.voice) {
            Future.microtask(() => _messenger.handlePlatformMessage(
                  'flutter_tts',
                  const StandardMethodCodec()
                      .encodeMethodCall(const MethodCall('speak.onStart')),
                  (_) {},
                ));
          }
        }
        if (call.method == 'stop') audio.speechStops++;
        return 1;
      },
    );
    return audio;
  }

  /// The sound playing now reaches its end.
  void finish() {
    final player = _players.values.singleWhere((player) => player.playing);
    player.playing = false;
    player.events?.success({'event': 'audio.onComplete'});
  }

  /// The device cannot play the current sound.
  void fail() => _players.values
      .singleWhere((player) => player.playing)
      .events
      ?.error(code: 'AndroidAudioError', message: 'broken file');

  Future<Object?> _onPlayerCall(MethodCall call) async {
    final arguments = call.arguments as Map;
    final id = arguments['playerId'] as String;
    if (call.method == 'create') {
      final player = _players[id] = _FakePlayer();
      _messenger.setMockStreamHandler(
        EventChannel('xyz.luan/audioplayers/events/$id'),
        MockStreamHandler.inline(
          onListen: (_, events) {
            player.events = events;
          },
        ),
      );
      return null;
    }
    final player = _players[id]!;
    switch (call.method) {
      case 'setSourceUrl':
        player.fileName = (arguments['url'] as String).split('/').last;
        player.events?.success({'event': 'audio.onPrepared', 'value': true});
      case 'setVolume':
        player.volume = arguments['volume'] as double;
      case 'resume':
        player.playing = true;
        started.add(player.fileName);
      case 'stop' || 'release' || 'dispose':
        player.playing = false;
    }
    return null;
  }
}

class _FakePlayer {
  MockStreamHandlerEventSink? events;
  String fileName = '';
  double volume = 1;
  bool playing = false;
}

class _FakeCache extends AudioCache {
  _FakeCache(this._audio);

  final FakeAudio _audio;

  @override
  Future<Uri> load(String fileName) async {
    await _audio.slowLoad?.future;
    return Uri.parse('/cache/$fileName');
  }
}

/// Moves the app through the states Android reports on the way to [state].
void changeAppState(WidgetTester tester, AppLifecycleState state) {
  const order = [
    AppLifecycleState.resumed,
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ];
  final from = order.indexOf(
    tester.binding.lifecycleState ?? AppLifecycleState.resumed,
  );
  final to = order.indexOf(state);
  final step = to > from ? 1 : -1;
  for (var i = from; i != to; i += step) {
    tester.binding.handleAppLifecycleStateChanged(order[i + step]);
  }
}
