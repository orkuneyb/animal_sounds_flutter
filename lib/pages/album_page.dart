import 'dart:math';

import 'package:animal_sounds_flutter/album/album_doors.dart';
import 'package:animal_sounds_flutter/album/index_tabs.dart';
import 'package:animal_sounds_flutter/album/sticker.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paw.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/nature/wooden_header.dart';
import 'package:animal_sounds_flutter/pages/achievements_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/favorites_page.dart';
import 'package:animal_sounds_flutter/pages/gallery_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/utils/open_page.dart';
import 'package:animal_sounds_flutter/widgets/fitted_name.dart';
import 'package:animal_sounds_flutter/widgets/page_banner.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// The album: a page for every home. A found animal is a sticker and opens
/// its stage; a missing one is an outline and leads to where it hides.
class AlbumPage extends StatefulWidget {
  const AlbumPage({super.key, this.start = 0});

  /// The place in the [walk] of the home that is opened first.
  final int start;

  @override
  State<AlbumPage> createState() => _AlbumPageState();
}

class _AlbumPageState extends State<AlbumPage> {
  late final PageController _pages = PageController(initialPage: widget.start);
  late int _current = widget.start;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _open(Widget page) => openPage(context, page);

  /// The stage of an animal that was found, or the home of a missing one. On
  /// the way back an ad may come.
  void _visit(Widget page) => openPage(context, page, thenBreak: true);

  /// Turns to page [i]. The pages between are not leafed through: each of
  /// them would have to draw its stickers.
  void _turnTo(int i) {
    if ((i - _current).abs() > 1) _pages.jumpToPage(i + (i > _current ? -1 : 1));
    if (MediaQuery.disableAnimationsOf(context)) return _pages.jumpToPage(i);
    _pages.animateToPage(i,
        duration: const Duration(milliseconds: 320), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final discovery = context.watch<DiscoveryProvider>();
    final size = MediaQuery.sizeOf(context), low = size.height < 480;
    final home = walk[_current], animals = animalsOf(home);
    final doors = AlbumDoors(
      upright: low,
      onFavorites: () => _open(const FavoritesPage()),
      onPaintings: () => _open(const GalleryPage()),
      onBadges: () => _open(const AchievementsPage()),
    );
    return Scaffold(
      body: KraftPaper(
        child: SafeArea(
          child: Column(
            children: [
              WoodenHeader(
                home.labelKey.tr(),
                end: Center(
                  child: FittedBox(
                    child: Text(
                      '${discovery.foundOf(animals)}/${animals.length}',
                      style: inkText(22),
                    ),
                  ),
                ),
              ),
              if (!low)
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: doors,
                    ),
                  ),
                ),
              Expanded(
                child: Row(
                  children: [
                    if (low)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 12),
                        child: doors,
                      ),
                    Expanded(
                      child: PageView.builder(
                        controller: _pages,
                        itemCount: walk.length,
                        onPageChanged: (i) => setState(() => _current = i),
                        itemBuilder: (context, i) =>
                            _buildPage(walk[i], discovery, size),
                      ),
                    ),
                    SizedBox(
                      width: (size.shortestSide * .18).clamp(66.0, 92.0),
                      child: IndexTabs(
                        homes: walk,
                        current: _current,
                        onChosen: _turnTo,
                      ),
                    ),
                  ],
                ),
              ),
              const PageBanner(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPage(AnimalHome home, DiscoveryProvider discovery, Size size) {
    final animals = animalsOf(home);
    return LayoutBuilder(
      builder: (context, room) {
        final wide = (size.shortestSide * .28).clamp(88.0, 190.0);
        return GridView.builder(
          key: PageStorageKey(home),
          padding: _edge,
          gridDelegate: _placesFor(animals.length, room.biggest, wide),
          itemCount: animals.length,
          itemBuilder: (context, i) {
            final found = discovery.isFound(animals[i].index);
            return _AlbumPlace(
              animal: animals[i],
              found: found,
              onTap: () => found
                  ? _visit(StagePage(animal: animals[i], animals: animals))
                  : _visit(
                      AnimalHomePage(home, start: _stopOf(home, animals[i]))),
            );
          },
        );
      },
    );
  }

  static const _edge = EdgeInsets.fromLTRB(12, 4, 12, 16);

  /// A home with few animals gets large stickers, as long as all [count] can
  /// be seen at once. Otherwise as many stand in a row as fit, each [wide].
  static SliverGridDelegate _placesFor(int count, Size room, double wide) {
    final most = (room.width / wide).floor().clamp(2, 8);
    final inner = _edge.deflateSize(room);
    for (var columns = 2; columns < most; columns++) {
      final width = inner.width / columns;
      final height = inner.height / (count / columns).ceil();
      if (height < width) continue;
      return SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: Touch.gap,
          mainAxisSpacing: Touch.gap,
          mainAxisExtent: min(height, width * 1.25) - Touch.gap);
    }
    return SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: most,
        crossAxisSpacing: Touch.gap,
        mainAxisSpacing: Touch.gap,
        childAspectRatio: .80);
  }

  static int _stopOf(AnimalHome home, Animal animal) =>
      stopsOf(home).indexWhere((stop) => stop.animals.contains(animal));
}

/// The place of one animal: its sticker, and its name once it was found.
class _AlbumPlace extends StatelessWidget {
  const _AlbumPlace({
    required this.animal,
    required this.found,
    required this.onTap,
  });

  final Animal animal;
  final bool found;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        semanticLabel: found ? animal.name.tr() : '${animal.name.tr()}, ?',
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, room) {
            final line = (room.maxHeight * .20).clamp(18.0, 40.0);
            return TouchFrame(
              // Found ones lie on the paper of the page, the others are still
              // to be drawn.
              ground: found ? SheetPainter.color : KraftPaper.faint,
              rim: 4,
              child: Column(
              children: [
                Expanded(child: Sticker(animal: animal, found: found)),
                SizedBox(
                  height: line,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: found
                        ? FittedName(animal.name.tr(),
                            style: inkText(line * .64))
                        : Center(
                            child: CustomPaint(
                              size: Size.square(line * .55),
                              painter: const PawPainter(KraftPaper.pencil),
                            ),
                          ),
                  ),
                ),
              ],
              ),
            );
          },
        ),
      );
}
