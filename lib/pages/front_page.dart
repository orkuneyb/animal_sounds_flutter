import 'package:animal_sounds_flutter/front/front_banner.dart';
import 'package:animal_sounds_flutter/front/front_bar.dart';
import 'package:animal_sounds_flutter/front/front_doors.dart';
import 'package:animal_sounds_flutter/front/round_card.dart';
import 'package:animal_sounds_flutter/pages/animals_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/map_page.dart';
import 'package:animal_sounds_flutter/pages/paint_choice_page.dart';
import 'package:animal_sounds_flutter/utils/system_bars.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:flutter/material.dart';

/// The app opens here: all animals, and four large pictures at the bottom
/// that lead to the planet, the paintings and the games.
///
/// Only the open place is built. The planet turns and holds large pictures,
/// and a weak phone needs both for what is seen.
class FrontPage extends StatefulWidget {
  const FrontPage({super.key, this.open = Place.animals});

  final Place open;

  @override
  State<FrontPage> createState() => _FrontPageState();
}

class _FrontPageState extends State<FrontPage> {
  late Place _open = widget.open;

  /// Goes along with the child from place to place, so that it stays one ad.
  final Widget _banner =
      BannerAdWidget(key: GlobalKey(), reserveSpace: true);

  /// A break where a full-screen ad may come, see [breakThen].
  void _go(Place place) {
    if (place == _open) return;
    breakThen(context, () {
      if (mounted) setState(() => _open = place);
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
        // The back button of the phone leads home first, and only from there
        // out of the app; never to an ad.
        canPop: _open == Place.animals,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _open = Place.animals);
        },
        child: SystemBars(
          // The buttons of the phone stand on the wooden board.
          onDark: true,
          child: Scaffold(
            body: FrontDoors(
              open: _go,
              child: FrontBanner(
                banner: _banner,
                child: switch (_open) {
                  Place.animals => const AnimalsPage(),
                  Place.explore => const MapPage(),
                  Place.paint => const PaintChoicePage(),
                  Place.play => const GamesPage(),
                },
              ),
            ),
            bottomNavigationBar: FrontBar(open: _open, onOpen: _go),
          ),
        ),
      );
}
