import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Simple audio recorder service using platform channels.
/// Falls back gracefully if recording is not available.
class AudioRecorderService {
  static const _channel = MethodChannel('com.devork.animalsounds/recorder');

  /// The recorder is written in Kotlin; iOS has none yet. Without it a parent
  /// would read that the microphone was refused, although nobody was asked.
  static bool get isSupported => defaultTargetPlatform != TargetPlatform.iOS;

  bool _isRecording = false;
  String? _currentPath;

  bool get isRecording => _isRecording;

  /// Check if microphone permission is granted.
  Future<bool> hasPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('hasPermission');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Request microphone permission.
  Future<bool> requestPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('requestPermission');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Start recording to a temporary file.
  Future<String?> startRecording() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final filePath =
          '${tempDir.path}/voice_recording_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _channel.invokeMethod('startRecording', {'path': filePath});
      _isRecording = true;
      _currentPath = filePath;
      return filePath;
    } catch (e) {
      _isRecording = false;
      return null;
    }
  }

  /// Stop recording and return the file path, or null when nothing usable was
  /// recorded, as when it is stopped in the moment it starts.
  Future<String?> stopRecording() async {
    try {
      await _channel.invokeMethod('stopRecording');
      _isRecording = false;
      return _currentPath;
    } catch (e) {
      _isRecording = false;
      return null;
    }
  }

  /// Delete a recorded file.
  void deleteFile(String? path) {
    if (path != null) {
      try {
        final file = File(path);
        if (file.existsSync()) {
          file.deleteSync();
        }
      } catch (_) {}
    }
  }

  /// Dispose resources.
  void dispose() {
    if (_isRecording) {
      stopRecording();
    }
  }
}
