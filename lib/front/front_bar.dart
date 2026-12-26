import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

import '../games/game_board.dart';
import '../map/planet_pictures.dart';
import '../map/shelf.dart';
import '../models/animal.dart';
import '../models/animal_traits.dart';
import '../nature/home_look.dart';
import '../nature/tones.dart';
import '../nature/touch.dart';
import '../widgets/animal_picture.dart';
import '../widgets/pressable.dart';

/// The four places of the first page.
enum Place {
  animals('place_animals', Color(0xFFFFD873)),
  explore('place_explore', Color(0xFF9BD3E8)),
  paint('place_paint', Color(0xFFF3B7A0)),
  play('place_play', Color(0xFFB5DB7C));

  const Place(this.word, this.ground);

  final String word;
  final Color ground;
}

/// Four large pictures on a wooden board, one for each [Place]. The word
/// below a picture is for grown-ups.
class FrontBar extends StatelessWidget {
  const FrontBar({super.key, required this.open, required this.onOpen});

  final Place open;
  final ValueChanged<Place> onOpen;

  /// The room above the pictures, where a card of the page may end, and below.
  static const double _above = Touch.gap, _below = 6;

  /// How high the board is on a window of this [size], without the bar of the
  /// phone below it.
  static double heightOn(Size size) =>
      _pictureOn(size) + (size.height < 480 ? 0 : _word) + _above + _below;

  static const double _word = 20;

  static double _pictureOn(Size size) => size.height < 480
      ? Touch.least
      : (size.shortestSide * .19).clamp(Touch.least, 104);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final picture = _pictureOn(size), words = size.height >= 480;
    return ClipRect(
      child: Stack(
        children: [
          const Positioned(
              left: -12, right: -12, top: 0, bottom: -10, child: ShelfBoard()),
          SafeArea(
            top: false,
            child: SizedBox(
              height: heightOn(size),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(5, _above, 5, _below),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Row(
                      spacing: Touch.gap,
                      children: [
                        for (final place in Place.values)
                          Expanded(
                            child: _Door(
                              place: place,
                              open: place == open,
                              side: picture,
                              word: words,
                              onTap: () => onOpen(place),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Door extends StatelessWidget {
  const _Door({
    required this.place,
    required this.open,
    required this.side,
    required this.word,
    required this.onTap,
  });

  final Place place;
  final bool open, word;
  final double side;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Semantics(
          selected: open,
          child: Pressable(
            semanticLabel: place.word.tr(),
            onTap: onTap,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: side,
                  child: TouchFrame(
                    ground: place.ground,
                    radius: side * .28,
                    rim: 4,
                    rimColor: open ? Tones.paw : Colors.white,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(side * .28 - 4),
                      child: _PlacePicture(place, side - 8),
                    ),
                  ),
                ),
                if (word)
                  SizedBox(
                    width: double.infinity,
                    height: FrontBar._word,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(place.word.tr(), style: carvedText(16)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

class _PlacePicture extends StatelessWidget {
  const _PlacePicture(this.place, this.side);

  final Place place;
  final double side;

  @override
  Widget build(BuildContext context) => switch (place) {
        Place.animals => Padding(
            padding: EdgeInsets.all(side * .04),
            child: AnimalPicture(Animal.pictureOf('dog'), shownWidth: side),
          ),
        Place.explore => _Planet(side),
        Place.paint => const GamePicture(GameKind.coloring),
        Place.play => const GamePicture(GameKind.quiz),
      };
}

/// The planet with the house on it, as the map shows it.
class _Planet extends StatelessWidget {
  const _Planet(this.side);

  final double side;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -side * .20,
            top: side * .62,
            child: Container(
              width: side * 1.40,
              height: side * 1.40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: HomeLook.of(AnimalHome.house).ground,
              ),
            ),
          ),
          Positioned(
            left: side * .12,
            top: side * .06,
            width: side * .76,
            height: side * .66,
            child: AnimalPicture(landOf(AnimalHome.house), shownWidth: side),
          ),
        ],
      );
}
