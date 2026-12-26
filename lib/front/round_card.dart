import 'dart:async';
import 'dart:math';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/animal.dart';
import '../nature/paper.dart';
import '../services/ad_breaks.dart';
import '../services/sound_stopper.dart';
import '../widgets/animal_picture.dart';

/// Goes on with [then]. If an ad waits, the card of a break and the ad come
/// first: the finger that brought the child here may tap once more, and that
/// tap must not land on an ad.
Future<void> breakThen(BuildContext context, VoidCallback then) async {
  final breaks = context.read<AdBreaks>();
  if (!breaks.adWaits) return breaks.take(then: then);
  await endRound(context, const []);
  then();
}

/// Ends a round on the page of all animals: the card with the animals that
/// were [heard], and behind it the full-screen ad. Then the child is back
/// where it was. Ask [AdBreaks.roundEnds] first: without an ad no card.
Future<void> endRound(BuildContext context, List<Animal> heard) async {
  final breaks = context.read<AdBreaks>();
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
    pageBuilder: (_, _, _) => RoundCard(heard: heard, onStuck: close),
    transitionsBuilder: (_, shown, _, child) =>
        FadeTransition(opacity: shown, child: child),
  );
  unawaited(navigator.push(card));
  await Future<void>.delayed(RoundCard.shown);
  // Nobody is there to see an ad any more.
  if (!SoundStopper.appOnScreen || !navigator.mounted) {
    close();
  } else {
    breaks.take(then: close);
  }
  return gone.future;
}

/// The end of a round, or a break between two pages: an animal waves, and
/// below it stand the ones that were heard. It takes no touch.
class RoundCard extends StatefulWidget {
  const RoundCard({super.key, required this.heard, required this.onStuck});

  /// The last ones first.
  final List<Animal> heard;

  /// Called when the ad behind it never came and never said so.
  final VoidCallback onStuck;

  /// How long it is seen before the ad.
  static const Duration shown = Duration(milliseconds: 1200);

  @override
  State<RoundCard> createState() => _RoundCardState();
}

class _RoundCardState extends State<RoundCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200));
  Timer? _watch;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    // Under an ad the app is not resumed, so this counts only while the card
    // is the last thing on the screen.
    _watch = Timer.periodic(const Duration(seconds: 1), (_) {
      final state = WidgetsBinding.instance.lifecycleState;
      if (state != null && state != AppLifecycleState.resumed) return;
      if (++_seconds >= 7) widget.onStuck();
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
    _watch?.cancel();
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final side = min(size.width * .62, size.height * .40);
    final small = min(56.0, size.width / 6.4);
    return PopScope(
      canPop: false,
      child: AbsorbPointer(
        child: Scaffold(
          body: KraftPaper(
            child: SafeArea(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _wave,
                      builder: (context, child) => Transform.rotate(
                        angle: sin(_wave.value * 4 * pi) * .10,
                        alignment: const Alignment(0, .9),
                        child: child,
                      ),
                      child: SizedBox.square(
                        dimension: side,
                        child: AnimalPicture(Animal.pictureOf('penguin'),
                            shownWidth: side),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: FittedBox(
                        child: Text('round_over'.tr(), style: inkText(30)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (widget.heard.isNotEmpty)
                      PaperSheet(
                        seed: 4,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final animal in widget.heard.take(5))
                              Padding(
                                padding: const EdgeInsets.all(2),
                                child: SizedBox.square(
                                  dimension: small,
                                  child: AnimalPicture(animal.imagePath,
                                      shownWidth: small),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
