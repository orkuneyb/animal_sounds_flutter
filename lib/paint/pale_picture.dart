import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../widgets/animal_picture.dart';

/// Takes the colours out of an animal and leaves it pale, as it waits for the
/// brush.
const ColorFilter paleAnimal = ColorFilter.matrix([
  .15, .30, .06, 0, 122, //
  .15, .30, .06, 0, 122, //
  .15, .30, .06, 0, 122, //
  0, 0, 0, 1, 0, //
]);

/// The picture of an animal without its colours, as large as its box.
///
/// A [ColorFiltered] would draw every one of them on a layer of its own. This
/// one filters the picture while it is drawn, which costs next to nothing.
class PalePicture extends StatefulWidget {
  const PalePicture(this.imagePath, {super.key, required this.shownWidth});

  final String imagePath;

  /// The width of the box in logical pixels, see [AnimalPicture].
  final double shownWidth;

  @override
  State<PalePicture> createState() => _PalePictureState();
}

class _PalePictureState extends State<PalePicture> {
  late final ImageStreamListener _listener =
      ImageStreamListener(_take, onError: (_, _) {});
  ImageStream? _stream;
  ImageInfo? _picture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(PalePicture old) {
    super.didUpdateWidget(old);
    if (old.imagePath != widget.imagePath) {
      _picture?.dispose();
      _picture = null;
    }
    _load();
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _picture?.dispose();
    super.dispose();
  }

  void _load() {
    final width = AnimalPicture.decodeWidth(
        widget.shownWidth, MediaQuery.devicePixelRatioOf(context));
    final stream =
        ResizeImage.resizeIfNeeded(width, null, AssetImage(widget.imagePath))
            .resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  void _take(ImageInfo picture, bool synchronous) {
    _picture?.dispose();
    _picture = picture;
    if (!synchronous) setState(() {});
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _PalePainter(_picture?.image),
        size: Size.infinite,
      );
}

class _PalePainter extends CustomPainter {
  const _PalePainter(this.picture);

  final ui.Image? picture;

  @override
  void paint(Canvas canvas, Size size) {
    if (picture case final picture?) {
      canvas.drawImageRect(
        picture,
        Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
        Offset.zero & size,
        Paint()
          ..colorFilter = paleAnimal
          ..filterQuality = FilterQuality.medium,
      );
    }
  }

  @override
  bool shouldRepaint(_PalePainter old) => old.picture != picture;
}
