import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// A picture of the app as the painters need it. Tells its listeners once it
/// is there; one that cannot be opened stays null and leaves its place empty.
class StagePicture extends ChangeNotifier {
  ImageStream? _stream;
  ImageInfo? _info;
  late final ImageStreamListener _listener =
      ImageStreamListener(_take, onError: (_, _) {});

  ui.Image? get image => _info?.image;

  /// Shows [asset] from now on; what was shown before goes at once.
  void load(String asset, ImageConfiguration configuration) {
    final stream = AssetImage(asset).resolve(configuration);
    if (stream.key == _stream?.key) return;
    _drop();
    _stream = stream..addListener(_listener);
  }

  void _take(ImageInfo info, bool synchronous) {
    _info?.dispose();
    _info = info;
    notifyListeners();
  }

  void _drop() {
    _stream?.removeListener(_listener);
    _stream = null;
    _info?.dispose();
    _info = null;
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }
}

/// The pictures that a page with many of them needs right now. What it no
/// longer needs is let go. Tells its listeners when one is there.
class HeldPictures extends ChangeNotifier {
  final Map<String, StagePicture> _pictures = {};

  Iterable<String> get held => _pictures.keys;

  /// The picture of [asset], or null as long as it is not there.
  ui.Image? operator [](String asset) => _pictures[asset]?.image;

  /// Holds the pictures of the [wanted] assets from now on, and no others.
  void hold(Set<String> wanted, ImageConfiguration configuration) {
    _pictures.removeWhere((asset, picture) {
      if (wanted.contains(asset)) return false;
      picture.dispose();
      return true;
    });
    for (final asset in wanted) {
      _pictures[asset] ??= StagePicture()
        ..addListener(notifyListeners)
        ..load(asset, configuration);
    }
  }

  @override
  void dispose() {
    for (final picture in _pictures.values) {
      picture.dispose();
    }
    super.dispose();
  }
}
