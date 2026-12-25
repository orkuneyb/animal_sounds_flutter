import 'package:flutter/widgets.dart';

/// The size of the screen and what the system bars cover.
const screenSizes = [
  (Size(320, 480), EdgeInsets.only(top: 24)),
  (Size(320, 480), EdgeInsets.only(top: 24, bottom: 48)),
  (Size(320, 568), EdgeInsets.only(top: 24, bottom: 48)),
  (Size(360, 640), EdgeInsets.only(top: 24, bottom: 48)),
  (Size(360, 800), EdgeInsets.only(top: 40, bottom: 16)),
  (Size(411, 914), EdgeInsets.only(top: 48, bottom: 24)),
  (Size(480, 320), EdgeInsets.only(top: 24)),
  (Size(568, 320), EdgeInsets.only(top: 24, right: 48)),
  (Size(640, 360), EdgeInsets.only(top: 24, left: 40, bottom: 16)),
  (Size(914, 411), EdgeInsets.only(left: 48, bottom: 24)),
  (Size(600, 600), EdgeInsets.only(top: 24, bottom: 24)),
  (Size(600, 1024), EdgeInsets.only(top: 24, bottom: 48)),
  (Size(800, 1280), EdgeInsets.only(top: 24, bottom: 48)),
  (Size(1280, 800), EdgeInsets.only(top: 24, bottom: 48)),
];
