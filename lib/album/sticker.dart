import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../nature/paper.dart';
import '../stage/stage_facts.dart';
import '../widgets/animal_picture.dart';

/// An animal in the album: a sticker with a white rim once it was found, an
/// outline drawn with a pencil before. One that is found while the album is
/// open gets stuck on.
///
/// The rim takes some forty copies of the picture. They are drawn once and
/// kept as one picture for as long as the sticker is near the screen.
class Sticker extends StatefulWidget {
  const Sticker({super.key, required this.animal, required this.found});

  final Animal animal;
  final bool found;

  @override
  State<Sticker> createState() => _StickerState();
}

class _StickerState extends State<Sticker> with SingleTickerProviderStateMixin {
  late final AnimationController _stick = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420), value: 1);
  late final ImageStreamListener _listener =
      ImageStreamListener(_take, onError: (_, _) {});
  ImageStream? _stream;

  /// The picture of the animal, let go as soon as the sticker is drawn.
  ImageInfo? _picture;
  ui.Image? _sticker;
  Size _size = Size.zero;

  @override
  void didUpdateWidget(Sticker old) {
    super.didUpdateWidget(old);
    if (old.animal == widget.animal && old.found == widget.found) return;
    if (widget.found && !old.found && !MediaQuery.disableAnimationsOf(context)) {
      _stick.forward(from: 0);
    }
    _load();
  }

  @override
  void dispose() {
    _drop();
    _sticker?.dispose();
    _stick.dispose();
    super.dispose();
  }

  void _drop() {
    _stream?.removeListener(_listener);
    _stream = null;
    _picture?.dispose();
    _picture = null;
  }

  /// Loads the picture no larger than it is shown.
  void _load() {
    _drop();
    if (_size.isEmpty) return;
    final side = _side(widget.animal, _size);
    final width =
        AnimalPicture.decodeWidth(side, MediaQuery.devicePixelRatioOf(context));
    // A picture that is there at once lets go of [_stream] right away.
    _stream = ResizeImage.resizeIfNeeded(
            width, null, AssetImage(widget.animal.imagePath))
        .resolve(createLocalImageConfiguration(context));
    _stream!.addListener(_listener);
  }

  void _take(ImageInfo info, bool synchronous) {
    _picture?.dispose();
    _picture = info;
    final before = _sticker;
    final after = drawSticker(
      info.image,
      widget.animal,
      _size,
      found: widget.found,
      pixels: MediaQuery.devicePixelRatioOf(context),
    );
    void change() => _sticker = after;
    // A picture that is there at once arrives in the middle of the layout.
    synchronous ? change() : setState(change);
    before?.dispose();
    _drop();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, room) {
          if (_size != room.biggest) {
            _size = room.biggest;
            _load();
          }
          return ScaleTransition(
            scale: Tween<double>(begin: 1.5, end: 1)
                .chain(CurveTween(curve: Curves.easeOutBack))
                .animate(_stick),
            child: RawImage(
              image: _sticker,
              width: _size.width,
              height: _size.height,
              fit: BoxFit.fill,
            ),
          );
        },
      );
}

/// How wide the whole picture is of which the animal fills a sticker [size].
double _side(Animal animal, Size size) {
  final box = boxOf(animal);
  final tall =
      min(size.height * .84, size.width * .82 / box.width * box.height);
  return tall / box.height;
}

/// Draws the sticker of [animal], [size] points large, with this many
/// [pixels] to a point, from its [picture].
ui.Image drawSticker(
  ui.Image picture,
  Animal animal,
  Size size, {
  required bool found,
  required double pixels,
}) {
  final box = boxOf(animal), side = _side(animal, size);
  final random = Random(animal.index * 31 + 5);
  // No child sticks every picture on straight.
  final lean = found ? (random.nextDouble() - .5) * .16 : 0.0;
  final whole = Rect.fromLTWH(
      0, 0, picture.width.toDouble(), picture.height.toDouble());
  // The middle of the animal, not of its picture, is in the middle.
  final place = Rect.fromLTWH(-side * box.middle,
      -side * (box.top + box.bottom) / 2, side, side);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..scale(pixels)
    ..translate(size.width / 2, size.height / 2);

  void copy(Offset off, Color? color) => canvas
    ..save()
    ..translate(off.dx, off.dy)
    ..rotate(lean)
    ..drawImageRect(
      picture,
      whole,
      place,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter =
            color == null ? null : ColorFilter.mode(color, BlendMode.srcIn),
    )
    ..restore();

  void ring(double by, Color color, [Offset off = Offset.zero]) {
    for (var i = 0; i < 20; i++) {
      final angle = i / 20 * 2 * pi;
      copy(off + Offset(cos(angle), sin(angle)) * by, color);
    }
  }

  if (found) {
    final rim = size.shortestSide * .036;
    canvas.saveLayer(null, Paint()..color = const Color(0x55000000));
    ring(rim, const Color(0xFF3A1E0B), Offset(rim * .5, rim));
    canvas.restore();
    ring(rim, Colors.white);
    copy(Offset.zero, null);
  } else {
    ring(size.shortestSide * .013, KraftPaper.pencil);
    copy(Offset.zero, KraftPaper.faint);
  }

  final drawing = recorder.endRecording();
  final image = drawing.toImageSync(
      (size.width * pixels).ceil(), (size.height * pixels).ceil());
  drawing.dispose();
  return image;
}
