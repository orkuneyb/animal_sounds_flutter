import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Leaves everything below a sliver where it is on the screen, although the
/// sliver is about to be taken out of the page. Call it before the build that
/// does so. Only the part that was scrolled away already is made up for.
void keepPlaceWithout(GlobalKey sliverKey, ScrollController scroll) {
  final sliver = sliverKey.currentContext?.findRenderObject();
  if (sliver is! RenderSliver) return;
  // A pinned header lies on top of what follows it.
  final hidden = sliver.constraints.scrollOffset + sliver.constraints.overlap;
  final height = sliver.geometry?.scrollExtent ?? 0;
  scroll.position.correctBy(-min(max(0.0, hidden), height));
}
