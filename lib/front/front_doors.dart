import 'package:flutter/widgets.dart';

import 'front_bar.dart';

/// Lets a page inside the first page open another of its four places, so that
/// two ways to one page lead to the same one.
class FrontDoors extends InheritedWidget {
  const FrontDoors({super.key, required this.open, required super.child});

  final ValueChanged<Place> open;

  /// Null on a page that stands alone.
  static ValueChanged<Place>? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FrontDoors>()?.open;

  @override
  bool updateShouldNotify(FrontDoors old) => false;
}
