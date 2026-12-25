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
