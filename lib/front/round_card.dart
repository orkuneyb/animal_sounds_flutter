import 'dart:async';
import 'dart:math';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../games/score_parts.dart';
import '../models/animal.dart';
import '../nature/paper.dart';
import '../providers/settings_provider.dart';
import '../services/ad_breaks.dart';
import '../services/name_reader.dart';
import '../widgets/animal_picture.dart';

/// Goes on with [then]. If an ad waits, the card of a break and the ad come
/// first: the finger that brought the child here may tap once more, and that
/// tap must not land on an ad.
Future<void> breakThen(BuildContext context, VoidCallback then) async {
  final breaks = context.read<AdBreaks>();
  if (!breaks.adWaits) return breaks.take(then: then);
  await _show(context, const []);
  then();
}

/// The end of a round on the page of all animals, see [AdBreaks.roundOver]:
/// a word of praise and the animals that were [heard]. It comes for everybody.
/// A full-screen ad may follow; then the child is back where it was.
Future<void> endRound(BuildContext context, List<Animal> heard) {
  context.read<AdBreaks>().roundEnded();
  return _show(context, heard);
}

Future<void> _show(BuildContext context, List<Animal> heard) {
  final navigator = Navigator.of(context);
  final gone = Completer<void>();
  late final PageRouteBuilder<void> card;
  void close() {
    if (gone.isCompleted) return;
    gone.complete();
    if (card.isActive) navigator.removeRoute(card);
  }

  card = PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (_, _, _) => RoundCard(heard: heard, onGone: close),
    transitionsBuilder: (_, shown, _, child) =>
        FadeTransition(opacity: shown, child: child),
  );
  unawaited(navigator.push(card));
  return gone.future;
}

/// The end of a round: an animal waves, and below it stand the ones that were
/// heard. Without them it is a short break between two pages.
///
/// It takes no touch in its first second. Then a touch ends it, or it goes by
/// itself. If an ad waits, that comes instead, but only when no finger has
/// touched the screen for a moment; for one that never rests it does not come.
class RoundCard extends StatefulWidget {
  const RoundCard({super.key, required this.heard, required this.onGone});

  /// The last ones first.
  final List<Animal> heard;

  /// Called once it is over, after the ad if one came.
  final VoidCallback onGone;

  static const Duration deaf = Duration(seconds: 1);
  static const Duration least = Duration(milliseconds: 1500);
  static const Duration most = Duration(seconds: 4);

  /// How long no finger may have touched the screen before an ad.
  static const Duration rest = Duration(milliseconds: 800);

  /// An ad that did not come after so long and never said so is given up.
  static const Duration _patience = Duration(seconds: 7);

  @override
  State<RoundCard> createState() => _RoundCardState();
}

class _RoundCardState extends State<RoundCard>
    with SingleTickerProviderStateMixin {
  static const Duration _beat = Duration(milliseconds: 100);

  late final AnimationController _wave = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200));
  final NameReader _reader = NameReader();
  late final Timer _clock;

  bool get _round => widget.heard.isNotEmpty;

  Duration _age = Duration.zero, _still = Duration.zero;
  int _fingers = 0;
  bool _touched = false;

  /// Since the ad was called, null before.
  Duration? _adCalled;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(_beat, (_) => _tick());
    if (!_round) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !context.read<SettingsProvider>().readNames) return;
      _reader.read('achievement_great_job'.tr(), context.locale.languageCode);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) && !_wave.isAnimating) {
      _wave.repeat();
    }
  }

  @override
  void dispose() {
    _clock.cancel();
    _reader.dispose();
    _wave.dispose();
    super.dispose();
  }

  void _tick() {
    final state = WidgetsBinding.instance.lifecycleState;
    final inFront = state == null || state == AppLifecycleState.resumed;
    if (_adCalled case final called?) {
      // Below an ad the app is not in front.
      if (!inFront) return;
      _adCalled = called + _beat;
      if (called >= RoundCard._patience) widget.onGone();
      return;
    }
    // Nobody is there to see an ad any more.
    if (!inFront) return widget.onGone();
    _age += _beat;
    _still = _fingers > 0 ? Duration.zero : _still + _beat;
    if (_age < RoundCard.least) return;
    final breaks = context.read<AdBreaks>();
    if (breaks.adWaits && (AdBreaks.roundAds || !_round)) {
      if (_still >= RoundCard.rest) {
        _adCalled = Duration.zero;
        breaks.take(then: widget.onGone);
      } else if (_age >= RoundCard.most) {
        widget.onGone();
      }
    } else if (_touched || _age >= RoundCard.most) {
      widget.onGone();
    }
  }

  void _touch() {
    _still = Duration.zero;
    if (_age >= RoundCard.deaf) _touched = true;
  }

  void _lift(PointerEvent event) {
    if (_fingers > 0) _fingers--;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final side = min(size.width * .62, size.height * .36);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) => _touch(),
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) {
          _fingers++;
          _touch();
        },
        onPointerUp: _lift,
        onPointerCancel: _lift,
        child: Scaffold(
          body: KraftPaper(
            child: SafeArea(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_round) ...[
                        const Stars(3, size: 44),
                        const SizedBox(height: 8),
                      ],
                      _buildWaving(side),
                      const SizedBox(height: 12),
                      Text(
                        (_round ? 'achievement_great_job' : 'round_over').tr(),
                        style: inkText(30),
                      ),
                      if (_round) ...[
                        const SizedBox(height: 16),
                        _buildHeard(min(56.0, size.width / 6.4)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWaving(double side) => AnimatedBuilder(
        animation: _wave,
        builder: (context, child) => Transform.rotate(
          angle: sin(_wave.value * 4 * pi) * .10,
          alignment: const Alignment(0, .9),
          child: child,
        ),
        child: SizedBox.square(
          dimension: side,
          child: AnimalPicture(Animal.pictureOf('penguin'), shownWidth: side),
        ),
      );

  /// Up to two rows, one animal after the other.
  Widget _buildHeard(double side) => PaperSheet(
        seed: 4,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 5 * (side + 4)),
          child: Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (final (i, animal) in widget.heard.take(10).indexed)
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : Duration(milliseconds: 260 + 90 * i),
                  curve: Interval(90 * i / (260 + 90 * i), 1,
                      curve: Curves.easeOutBack),
                  builder: (context, grown, child) =>
                      Transform.scale(scale: grown, child: child),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: SizedBox.square(
                      dimension: side,
                      child: AnimalPicture(animal.imagePath, shownWidth: side),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
}
