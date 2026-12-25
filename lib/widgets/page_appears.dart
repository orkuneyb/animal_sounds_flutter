import 'package:flutter/material.dart';

/// Tells a page when it is about to come (back) on the screen: its tab was
/// chosen, or the page that covered it begins to leave.
mixin PageAppears<T extends StatefulWidget> on State<T> {
  Animation<double>? _cover;
  bool _tabChosen = false;
  bool _onScreen = false;

  /// Called right before the build of the first frame that shows the page, so
  /// what changes here is in place before anyone can see or touch it.
  void onPageAppears();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tabChosen = Visibility.of(context);
    final cover = ModalRoute.of(context)?.secondaryAnimation;
    if (cover != _cover) {
      _cover?.removeStatusListener(_onCoverChanged);
      _cover = cover?..addStatusListener(_onCoverChanged);
    }
    _update();
  }

  @override
  void dispose() {
    _cover?.removeStatusListener(_onCoverChanged);
    super.dispose();
  }

  void _onCoverChanged(AnimationStatus status) => setState(_update);

  void _update() {
    // A covering page hides this one only once it has fully arrived. It no
    // longer does as soon as it moves, also under a back gesture.
    final onScreen = _tabChosen && _cover?.status != AnimationStatus.completed;
    if (onScreen && !_onScreen) onPageAppears();
    _onScreen = onScreen;
  }
}
