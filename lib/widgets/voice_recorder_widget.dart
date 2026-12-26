import 'dart:async';

import 'package:animal_sounds_flutter/nature/board_button.dart';
import 'package:animal_sounds_flutter/nature/fill_bar.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paw.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/services/audio_recorder_service.dart';
import 'package:animal_sounds_flutter/services/sound_player.dart';
import 'package:animal_sounds_flutter/services/sound_stopper.dart';
import 'package:animal_sounds_flutter/widgets/sound_wave_animation.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

/// The possible states of the voice recorder widget.
enum RecorderState { idle, recording, recorded }

/// A child-friendly "You Try!" voice recorder widget.
///
/// Allows children to record their imitation of an animal sound, then play
/// it back side-by-side with the original for comparison.
class VoiceRecorderWidget extends StatefulWidget {
  /// The asset path of the original animal sound for comparison playback.
  final String animalSoundPath;

  /// The name of the animal, used for display labels.
  final String animalName;

  const VoiceRecorderWidget({
    super.key,
    required this.animalSoundPath,
    required this.animalName,
  });

  @override
  State<VoiceRecorderWidget> createState() => _VoiceRecorderWidgetState();
}

class _VoiceRecorderWidgetState extends State<VoiceRecorderWidget>
    with TickerProviderStateMixin {
  final AudioRecorderService _recorder = AudioRecorderService();

  /// Plays both the animal and the child's voice, so starting one always
  /// stops the other.
  late final SoundPlayer _player = SoundPlayer(
    onPlayingChanged: (playing) {
      if (mounted) setState(() => _isPlaying = playing);
    },
  );

  RecorderState _state = RecorderState.idle;
  String? _recordedFilePath;
  int _recordingSeconds = 0;
  Timer? _recordingTimer;

  /// True while the microphone is being opened or closed, so that a second
  /// tap cannot open it twice.
  bool _isBusy = false;

  /// True once the microphone was not allowed. Said on the sheet itself: a
  /// message at the bottom of the page would lie behind it.
  bool _isRefused = false;

  bool _isPlaying = false;
  bool _playsRecording = false;
  bool get _isPlayingAnimal => _isPlaying && !_playsRecording;
  bool get _isPlayingRecorded => _isPlaying && _playsRecording;

  // Animation for the pulsing record indicator
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  static const int _maxRecordingSeconds = 10;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // The microphone never stays on when the app leaves the screen.
    SoundStopper.add(_stopRecording);
  }

  @override
  void dispose() {
    SoundStopper.remove(_stopRecording);
    _recordingTimer?.cancel();
    _pulseController.dispose();
    _recorder.dispose();
    _player.dispose();
    _deleteRecording();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Recording logic
  // ---------------------------------------------------------------------------

  Future<void> _startRecording() async {
    if (_isBusy || _state != RecorderState.idle) return;
    _isBusy = true;
    try {
      var hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        hasPermission = await _recorder.requestPermission();
      }
      // The sheet may have been closed while the permission was asked for.
      if (!mounted) return;
      if (!hasPermission) {
        setState(() => _isRefused = true);
        return;
      }
      _isRefused = false;

      final filePath = await _recorder.startRecording();
      if (filePath == null) {
        debugPrint('Failed to start recording');
        return;
      }
      if (!mounted || !SoundStopper.appOnScreen) {
        // Closed or left while the microphone was opening: nobody else
        // would turn it off again.
        await _recorder.stopRecording();
        _recorder.deleteFile(filePath);
        return;
      }

      setState(() {
        _state = RecorderState.recording;
        _recordingSeconds = 0;
        _recordedFilePath = filePath;
      });

      _pulseController.repeat(reverse: true);

      _recordingTimer?.cancel();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return timer.cancel();
        setState(() {
          _recordingSeconds++;
        });
        if (_recordingSeconds >= _maxRecordingSeconds) {
          _stopRecording();
        }
      });
    } catch (e) {
      debugPrint('Error starting recording: $e');
    } finally {
      _isBusy = false;
    }
  }

  Future<void> _stopRecording() async {
    if (_isBusy || _state != RecorderState.recording) return;
    _isBusy = true;
    try {
      _recordingTimer?.cancel();
      _pulseController.stop();
      _pulseController.reset();

      final path = await _recorder.stopRecording();
      // Nothing usable was recorded: back to the start, without a play button.
      if (path == null) _deleteRecording();

      if (mounted) {
        setState(() {
          _state =
              path == null ? RecorderState.idle : RecorderState.recorded;
          _recordedFilePath = path;
          if (path == null) _recordingSeconds = 0;
        });
      }
    } catch (e) {
      debugPrint('Error stopping recording: $e');
    } finally {
      _isBusy = false;
    }
  }

  Future<void> _playAnimalSound() async {
    if (_isPlayingAnimal) return _player.stop();
    setState(() => _playsRecording = false);
    await _player.play(widget.animalSoundPath);
  }

  Future<void> _playRecordedSound() async {
    if (_isPlayingRecorded) return _player.stop();
    final path = _recordedFilePath;
    if (path == null) return;
    setState(() => _playsRecording = true);
    await _player.playFile(path);
  }

  void _recordAgain() {
    _player.stop();
    _deleteRecording();
    setState(() {
      _state = RecorderState.idle;
      _recordedFilePath = null;
      _recordingSeconds = 0;
    });
  }

  void _deleteRecording() {
    _recorder.deleteFile(_recordedFilePath);
    _recordedFilePath = null;
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.mic_rounded, color: Tones.leafDark, size: 28),
              const SizedBox(width: 8),
              Flexible(child: Text('you_try'.tr(), style: inkText(22))),
            ],
          ),
          const SizedBox(height: 10),
          ...switch (_state) {
            RecorderState.idle => _buildIdle(),
            RecorderState.recording => _buildRecording(),
            RecorderState.recorded => _buildRecorded(),
          },
        ],
      );

  List<Widget> _buildIdle() => [
        if (_isRefused)
          Semantics(
            liveRegion: true,
            child: Text('mic_permission_denied'.tr(),
                textAlign: TextAlign.center,
                style: readText(16, color: Tones.berryDark)),
          )
        else
          Text('you_try_description'.tr(),
              textAlign: TextAlign.center, style: readText(16)),
        const SizedBox(height: 18),
        BoardButton(
          label: 'start_recording'.tr(),
          icon: Icons.mic_rounded,
          wide: false,
          onTap: _startRecording,
        ),
      ];

  List<Widget> _buildRecording() => [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _pulseAnimation,
              child: const SizedBox.square(
                dimension: 18,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: Tones.berry),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text('recording'.tr(),
                  style: inkText(18, color: Tones.berryDark)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const SoundWaveAnimation(maxHeight: 36),
        const SizedBox(height: 10),
        Text('${_recordingSeconds}s / ${_maxRecordingSeconds}s',
            style: inkText(20)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: FillBar(_recordingSeconds / _maxRecordingSeconds),
        ),
        const SizedBox(height: 10),
        BoardButton(
          label: 'stop_recording'.tr(),
          icon: Icons.stop_rounded,
          wood: Wood.plain,
          wide: false,
          onTap: _stopRecording,
        ),
      ];

  List<Widget> _buildRecorded() => [
        Text('compare_sounds'.tr(),
            textAlign: TextAlign.center, style: readText(16)),
        const SizedBox(height: 14),
        // As high as the one with the longer words.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Voice(
                  label: 'animal_sound'.tr(),
                  isPlaying: _isPlayingAnimal,
                  onTap: _playAnimalSound,
                  sign: PawFace(
                    size: 62,
                    icon: _isPlayingAnimal
                        ? Icons.stop_rounded
                        : Icons.volume_up_rounded,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Voice(
                  label: 'your_voice'.tr(),
                  isPlaying: _isPlayingRecorded,
                  onTap: _playRecordedSound,
                  // Not a paw: only animals call with it.
                  sign: CircleAvatar(
                    radius: 29,
                    backgroundColor: Tones.leafDark,
                    child: Icon(
                      _isPlayingRecorded
                          ? Icons.stop_rounded
                          : Icons.mic_rounded,
                      size: 32,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_isPlaying) ...[
          const SizedBox(height: 12),
          SoundWaveAnimation(
            barCount: 5,
            color: _playsRecording ? Tones.leafDark : Tones.pawDark,
            maxHeight: 28,
          ),
        ],
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 24,
          children: [
            LogButton(
              size: Touch.least,
              icon: Icons.refresh_rounded,
              label: 'record_again'.tr(),
              onTap: _recordAgain,
            ),
            LogButton(
              size: Touch.least,
              icon: Icons.delete_rounded,
              color: Tones.berryDark,
              label: 'delete'.tr(),
              onTap: _recordAgain,
            ),
          ],
        ),
      ];
}

/// One of the two voices to compare.
class _Voice extends StatelessWidget {
  const _Voice({
    required this.sign,
    required this.label,
    required this.isPlaying,
    required this.onTap,
  });

  final Widget sign;
  final String label;
  final bool isPlaying;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PaperTile(
        color: Tones.heartwood,
        edge: isPlaying ? Tones.leafDark : null,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        label: label,
        onTap: onTap,
        child: Column(
          children: [
            sign,
            const SizedBox(height: 10),
            Text(label, textAlign: TextAlign.center, style: inkText(16)),
          ],
        ),
      );
}
