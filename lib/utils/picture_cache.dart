import 'package:flutter/painting.dart';

/// Keeps no more decoded pictures than this. Flutter would keep 100 MB, and
/// the album and the map fill whatever there is. On a phone with 8 GB half of
/// it was as smooth and took 33 MB less on average; less than that was not
/// tried on a weak phone, where a picture takes longer to open again.
void limitPictureCache() =>
    PaintingBinding.instance.imageCache.maximumSizeBytes = 50 << 20;
