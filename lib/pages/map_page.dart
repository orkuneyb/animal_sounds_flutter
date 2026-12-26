import 'package:animal_sounds_flutter/map/map_layout.dart';
import 'package:animal_sounds_flutter/map/planet_model.dart';
import 'package:animal_sounds_flutter/map/planet_painter.dart';
import 'package:animal_sounds_flutter/map/planet_pictures.dart';
import 'package:animal_sounds_flutter/map/shelf.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/pages/album_page.dart';
import 'package:animal_sounds_flutter/pages/animal_home_page.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/games_page.dart';
import 'package:animal_sounds_flutter/pages/gear_page.dart';
import 'package:animal_sounds_flutter/pages/today_page.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/utils/open_page.dart';
import 'package:animal_sounds_flutter/utils/system_bars.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

/// The first page: a small planet with the twelve homes on it. A finger turns
/// it; a tap walks into the home on top.
class MapPage extends StatefulWidget {
  const MapPage({super.key, this.start = 0});

  /// The place of the walk that is on top at first.
  final int start;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage>
    with SingleTickerProviderStateMixin {
  late final PlanetModel _planet = PlanetModel(start: widget.start.toDouble());
  final PlanetPictures _pictures = PlanetPictures();
  PlanetStamps? _stamps;

  /// The short side of the window and its pixels to a point, which the
  /// [_stamps] were made for.
  (double, double)? _stampedFor;
  late final Ticker _ticker = createTicker(_tick);
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _planet.top.addListener(_loadPictures);
    _ticker.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _planet.calm = MediaQuery.disableAnimationsOf(context);
    _stamp();
    _loadPictures();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _planet.dispose();
    _pictures.dispose();
    _stamps?.dispose();
    super.dispose();
  }

  /// Makes the stamps, and makes them anew when a foldable is opened.
  void _stamp() {
    final screen = MediaQuery.sizeOf(context);
    final pixels = MediaQuery.devicePixelRatioOf(context);
    if (_stampedFor == (screen.shortestSide, pixels)) return;
    _stampedFor = (screen.shortestSide, pixels);
    _stamps?.dispose();
    _stamps = PlanetStamps(screen, pixels);
  }

  void _tick(Duration now) {
    _planet.tick((now - _lastTick).inMicroseconds / 1e6);
    _lastTick = now;
  }

  void _loadPictures() => _pictures.show(
      _planet.top.value, createLocalImageConfiguration(context));

  void _open(Widget page) => openPage(context, page);

  /// Walks into the home on top. The way back to the map is the one place
  /// here where an ad may come.
  void _enter() =>
      openPage(context, AnimalHomePage(_planet.home), thenBreak: true);

  void _tap(Offset point, MapLayout place) {
    final there = _planet.placeAt(point, place);
    if (there == null) return;
    there == _planet.top.value ? _enter() : _planet.turnTo(there);
  }

  @override
  Widget build(BuildContext context) => SystemBars(
        // The buttons of the phone stand on the wooden shelf.
        onDark: true,
        child: Scaffold(
          body: LayoutBuilder(
            builder: (context, room) => _buildMap(
              MapLayout(
                room.biggest,
                MediaQuery.viewPaddingOf(context),
                Directionality.of(context),
                banner: !context
                    .select((PurchaseProvider purchase) => purchase.adsRemoved),
              ),
            ),
          ),
        ),
      );

  Widget _buildMap(MapLayout place) {
    final words = MaterialLocalizations.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapUp: (details) => _tap(details.localPosition, place),
      onHorizontalDragStart: (_) => _planet.drag(0),
      onHorizontalDragUpdate: (details) =>
          _planet.drag(-place.way * details.delta.dx / place.arc),
      onHorizontalDragEnd: (details) => _planet
          .letGo(-place.way * (details.primaryVelocity ?? 0) / place.arc),
      onHorizontalDragCancel: () => _planet.letGo(0),
      child: Stack(
        children: [
          Positioned.fill(child: _buildPlanet(place)),
          Positioned.fromRect(rect: place.sign, child: _buildSign(place)),
          if (place.banner case final ad?)
            Positioned.fromRect(
                rect: ad, child: const BannerAdWidget(reserveSpace: true)),
          Positioned.fromRect(
            rect: place.search,
            child: LogButton(
              size: place.search.width,
              icon: Icons.search_rounded,
              label: words.searchFieldLabel,
              onTap: () => _open(const AnimalListPage()),
            ),
          ),
          Positioned.fromRect(
            rect: place.settings,
            child: LogButton(
              size: place.settings.width,
              icon: Icons.settings_rounded,
              label: 'settings'.tr(),
              onTap: () => _open(const GearPage()),
            ),
          ),
          Positioned(
            left: -12,
            right: -12,
            top: place.shelfTop + place.shelf.first.height * .50,
            bottom: -8,
            child: const RepaintBoundary(child: ShelfBoard()),
          ),
          for (final (rect, item) in [
            (
              place.shelf[0],
              ShelfItem(
                icon: Icons.wb_sunny_rounded,
                color: Tones.paw,
                word: 'today'.tr(),
                onTap: () => _open(const TodayPage()),
              ),
            ),
            (
              place.shelf[1],
              ShelfItem(
                icon: Icons.extension_rounded,
                color: Tones.leafDark,
                word: 'tab_games'.tr(),
                onTap: () => _open(const GamesPage()),
              ),
            ),
            (
              place.shelf[2],
              ShelfItem(
                icon: Icons.auto_stories_rounded,
                color: Tones.berry,
                word: 'album'.tr(),
                onTap: () => _open(const AlbumPage()),
              ),
            ),
          ])
            Positioned.fromRect(rect: rect, child: item),
        ],
      ),
    );
  }

  Widget _buildPlanet(MapLayout place) => RepaintBoundary(
        child: Consumer<DiscoveryProvider>(
          builder: (context, discovery, _) => CustomPaint(
            painter: PlanetPainter(
              model: _planet,
              place: place,
              pictures: _pictures,
              stamps: _stamps!,
              found: [
                for (final home in walk)
                  discovery.foundOf(animalsOf(home)) / animalsOf(home).length,
              ],
            ),
          ),
        ),
      );

  /// The name of the home on top. For a screen reader it is the whole map: a
  /// button that opens the home, and a slider that turns the planet.
  Widget _buildSign(MapLayout place) => ValueListenableBuilder(
        valueListenable: _planet.top,
        builder: (context, top, _) => Consumer<DiscoveryProvider>(
          builder: (context, discovery, _) {
            String nameOf(int at) => PlanetModel.homeOf(at).labelKey.tr();
            final animals = animalsOf(PlanetModel.homeOf(top));
            final found = discovery.foundOf(animals);
            return Semantics(
              container: true,
              button: true,
              slider: true,
              excludeSemantics: true,
              value: '${nameOf(top)}, $found/${animals.length}',
              increasedValue: nameOf(top + 1),
              decreasedValue: nameOf(top - 1),
              onTap: _enter,
              onIncrease: () => _planet.turnTo(top + 1),
              onDecrease: () => _planet.turnTo(top - 1),
              child: Align(
                alignment: Alignment.topCenter,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _enter,
                  child: RepaintBoundary(
                    child: HomeSign(
                      name: nameOf(top),
                      found: found,
                      all: animals.length,
                      height: place.sign.height,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
}
