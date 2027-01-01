import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
// Part of audioplayers itself; only needed to reset it between tests.
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:audioplayers_platform_interface/src/global_audioplayers_platform.dart';
// ignore: depend_on_referenced_packages
import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:animal_sounds_flutter/services/voices.dart';
import 'package:flutter/foundation.dart';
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

  /// The only languages the device can speak; null for all of them.
  Set<String>? deviceLanguages;

  /// Texts handed to the speech engine, and how often it was stopped.
  final List<String> spoken = [];
  int speechStops = 0;

  /// How loud the voice of the device was asked to speak.
  double? speechVolume;

  /// The language each spoken text was read in.
  final List<String?> spokenIn = [];
  String? _language;

  final Map<String, _FakePlayer> _players = {};

  /// When set, sounds take until this completes to load.
  Completer<void>? slowLoad;

  /// True for a phone without any room: no sound can be unpacked to a file.
  bool noRoom = false;

  /// True when a file must lie where the plugin is sent, as on a phone.
  bool looksForFiles = false;

  /// The sounds that were handed over as bytes, by file name.
  final List<String> fromMemory = [];

  /// File names of the sounds playing right now, without the voice.
  List<String> get playing => [
        for (final player in _players.values)
          if (player.playing) player.fileName,
      ];

  /// The recorded voice that is heard right now, and how loud.
  _FakeReading? _reading;
  double? get voiceVolume => _reading?.volume;

  /// False for a device that cannot play the recordings.
  bool playsRecordings = true;

  /// How many texts were read by the voice of the device, for want of a
  /// recording.
  int byDevice = 0;

  /// The install that the running test looks at.
  static FakeAudio? current;

  /// The recorded voice reaches the end of what it reads.
  void finishRecording() => _endReading('ended');

  /// A call, or another app, takes the sound away from whatever is heard.
  void takeSoundAway() {
    _endReading('stopped');
    _loseFocus();
  }

  /// While the phone rings nobody else is given the sound.
  bool ringing = false;

  static const _focusChannel =
      MethodChannel('com.devork.animalsounds/focus');

  /// Who holds the sound; as in Android, a newer one takes it from the others.
  final Set<int> _focused = {};

  void _loseFocus() {
    for (final id in _focused.toList()) {
      _focused.remove(id);
      _messenger.handlePlatformMessage(
        _focusChannel.name,
        const StandardMethodCodec().encodeMethodCall(MethodCall('lost', id)),
        (_) {},
      );
    }
  }

  Future<Object?> _onFocusCall(MethodCall call) async {
    final id = call.arguments as int;
    if (call.method == 'leave') _focused.remove(id);
    if (call.method != 'take') return null;
    if (ringing) return false;
    _loseFocus();
    return _focused.add(id);
  }

  void _endReading(String how) {
    final reading = _reading;
    _reading = null;
    reading?.over.complete(how);
  }

  /// The Android side of [Voices]: it answers when a recording is over.
  Future<Object?> _onVoicesCall(MethodCall call) async {
    final arguments = call.arguments as Map;
    switch (call.method) {
      case 'play':
        _endReading('stopped');
        if (!playsRecordings) return 'failed';
        if (ringing) return 'stopped';
        _loseFocus();
        final language = arguments['language'] as String;
        spoken.add(_indexes[language]!
            .entries
            .firstWhere((entry) => '${entry.value}.ogg' == arguments['name'])
            .key);
        spokenIn.add(language);
        final reading = _reading = _FakeReading(
            arguments['id'] as int, arguments['volume'] as double);
        return reading.over.future;
      case 'stop':
        if (_reading?.id == arguments['id']) {
          speechStops++;
          _endReading('stopped');
        }
    }
    return null;
  }

  /// The recordings of every language of the app; none where there is no
  /// folder.
  static final Map<String, Map<String, String>> _indexes = {
    for (final language in const [
      'tr', 'en', 'de', 'es', 'pt', 'ru', 'ar', 'hi', //
    ])
      language: _read(File('${voiceFolder(language)}/index.json')),
  };

  /// Where the recordings of a [language] lie.
  static String voiceFolder(String language) =>
      'android/app/src/main/assets/voice#lang_$language';

  static Map<String, String> _read(File file) => file.existsSync()
      ? (jsonDecode(file.readAsStringSync()) as Map).cast<String, String>()
      : const {};

  /// Volume of the sound playing now.
  double get volume =>
      _players.values.singleWhere((player) => player.playing).volume;

  static TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  static FakeAudio install() {
    final audio = current = FakeAudio._();
    Voices.setForTest(_indexes);
    _messenger.setMockMethodCallHandler(Voices.channel, audio._onVoicesCall);
    _messenger.setMockMethodCallHandler(_focusChannel, audio._onFocusCall);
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
          // The engine then stays with the language it had.
          final known = audio.deviceLanguages;
          if (known != null && !known.contains(call.arguments)) return 0;
          audio._language = call.arguments as String;
        }
        if (call.method == 'speak') {
          audio.byDevice++;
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
        if (call.method == 'setVolume') {
          audio.speechVolume = (call.arguments as num).toDouble();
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
        final url = arguments['url'] as String;
        // On Windows, where the tests run, the path begins with "/C:".
        final file = File(url.replaceFirst(RegExp('^/(?=[A-Za-z]:)'), ''));
        if (looksForFiles && !file.existsSync()) {
          // Nothing tells that it is prepared, so that the plugin passes this
          // on only when it has waited for that in vain, after 30 seconds.
          throw PlatformException(
              code: 'AndroidAudioError', message: 'Failed to set source.');
        }
        player.fileName = url.split('/').last;
        player.events?.success({'event': 'audio.onPrepared', 'value': true});
      case 'setSourceBytes':
        player.fileName = _nameOf(arguments['bytes'] as Uint8List);
        fromMemory.add(player.fileName);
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

/// The sound of the app that consists of these [bytes].
String _nameOf(Uint8List bytes) => Directory('assets/animal_sounds')
    .listSync()
    .whereType<File>()
    .firstWhere((file) =>
        file.lengthSync() == bytes.length &&
        listEquals(file.readAsBytesSync(), bytes))
    .uri
    .pathSegments
    .last;

class _FakePlayer {
  MockStreamHandlerEventSink? events;
  String fileName = '';
  double volume = 1;
  bool playing = false;
}

/// A recording that is heard until [over].
class _FakeReading {
  _FakeReading(this.id, this.volume);

  final int id;
  final double volume;
  final Completer<String> over = Completer();
}

class _FakeCache extends AudioCache {
  _FakeCache(this._audio);

  final FakeAudio _audio;

  @override
  Future<Uri> load(String fileName) async {
    await _audio.slowLoad?.future;
    if (_audio.noRoom) {
      throw FileSystemException('Creation failed', '/cache/$fileName',
          const OSError('No space left on device', 28));
    }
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
