import 'package:flutter/material.dart';

/// An animal picture for grids and lists, decoded at the size it is shown.
///
/// The files are [fileWidth] wide and high, one megabyte each once decoded. Decoding them
/// smaller lets a long grid stay in memory without losing sharpness.
class AnimalPicture extends StatelessWidget {
  const AnimalPicture(
    this.imagePath, {
    super.key,
    required this.shownWidth,
    this.errorBuilder,
  });

  final String imagePath;

  /// The width of the box the picture fills, in logical pixels.
  final double shownWidth;
  final ImageErrorWidgetBuilder? errorBuilder;

  /// How wide the shipped files are; test/pictures_test.dart holds them to it.
  static const fileWidth = 512;

  /// Widths are rounded up to this step, so that slightly different boxes
  /// share one decoded picture.
  static const _step = 32;

  /// The width to decode for [shownWidth] on a screen with [pixelRatio], or
  /// null when the full file is needed.
  @visibleForTesting
  static int? decodeWidth(double shownWidth, double pixelRatio) {
    final width = (shownWidth * pixelRatio / _step).ceil() * _step;
    return width < fileWidth ? width : null;
  }

  @override
  Widget build(BuildContext context) => Image.asset(
        imagePath,
        fit: BoxFit.contain,
        cacheWidth:
            decodeWidth(shownWidth, MediaQuery.devicePixelRatioOf(context)),
        errorBuilder: errorBuilder,
      );
}
