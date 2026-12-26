import 'dart:io';

import 'package:animal_sounds_flutter/utils/picture_cache.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// How many decoded pictures the app keeps. Flutter keeps 100 MB, which the
/// album and the map fill; half of it was as smooth and needs less memory.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('fifty megabytes of pictures are kept', () {
    final cache = PaintingBinding.instance.imageCache;
    final usual = cache.maximumSizeBytes;
    addTearDown(() => cache.maximumSizeBytes = usual);
    limitPictureCache();
    expect(cache.maximumSizeBytes, 50 * 1024 * 1024);
  });

  test('the app does it before its first page', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main.indexOf('limitPictureCache();'), greaterThan(0));
    expect(main.indexOf('limitPictureCache();'),
        lessThan(main.indexOf('runApp(')));
  });
}
