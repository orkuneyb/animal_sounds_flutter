import 'package:animal_sounds_flutter/home/home_layout.dart';
import 'package:animal_sounds_flutter/home/home_model.dart';
import 'package:animal_sounds_flutter/home/home_painters.dart';
import 'package:animal_sounds_flutter/home/resident.dart';
import 'package:animal_sounds_flutter/map/walk.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/stage/stage_picture.dart';
import 'package:animal_sounds_flutter/utils/system_bars.dart';
import 'package:animal_sounds_flutter/widgets/banner_ad_widget.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

/// Inside a home: a walk from stop to stop. Animals that were found stand in
/// the open, the others look out from behind something. A tap leads to the
/// stage of the animal.
class AnimalHomePage extends StatefulWidget {
  const AnimalHomePage(this.home, {super.key, this.start = 0});

  final AnimalHome home;

  /// The stop shown first.
  final int start;

  @override
  State<AnimalHomePage> createState() => _AnimalHomePageState();
}

class _AnimalHomePageState extends State<AnimalHomePage>
    with SingleTickerProviderStateMixin {
  final HomeModel _model = HomeModel();
  final HeldPictures _pictures = HeldPictures();
  late final List<Stop> _stops = stopsOf(widget.home);
  late final PageController _pages = PageController(initialPage: widget.start);
  late int _stop = widget.start;
  late final Ticker _ticker = createTicker(_tick);
  Duration _lastTick = Duration.zero;

  /// The child is on the stage of an animal. Whoever is met there comes out
  /// here afterwards, when it can be seen.
  bool _away = false;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _model.calm = MediaQuery.disableAnimationsOf(context);
    _loadPictures();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _pages.dispose();
    _pictures.dispose();
    _model.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    _model.tick((now - _lastTick).inMicroseconds / 1e6);
    _lastTick = now;
  }

  /// This stop and the ones beside it: a finger may already pull them in.
  void _loadPictures() => _pictures.hold({
        for (final (i, stop) in _stops.indexed)
          if ((i - _stop).abs() <= 1) ...[
            stop.scene.picture,
            stop.scene.hides,
            for (final animal in stop.animals) animal.imagePath,
          ],
      }, createLocalImageConfiguration(context));

  void _arrive(int stop) {
    setState(() => _stop = stop);
    _loadPictures();
  }

  Future<void> _open(Animal animal) async {
    _away = true;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            StagePage(animal: animal, animals: animalsOf(widget.home)),
      ),
    );
    if (mounted) setState(() => _away = false);
  }

  @override
  Widget build(BuildContext context) => SystemBars(
        onDark: _darkGround.contains(widget.home),
        child: Scaffold(
          body: LayoutBuilder(
            builder: (context, room) => _buildHome(
              HomeLayout(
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

  /// Homes whose picture is dark at its lower edge.
  static const Set<AnimalHome> _darkGround = {
    AnimalHome.forest,
    AnimalHome.jungle,
    AnimalHome.meadow,
    AnimalHome.mountain,
  };

  Widget _buildHome(HomeLayout place) {
    final discovery = context.watch<DiscoveryProvider>();
    final animals = animalsOf(widget.home);
    return Stirring(
      child: Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: LandscapePainter(
                scenes: [for (final stop in _stops) stop.scene],
                pages: _pages,
                pictures: _pictures,
                mirrored: Directionality.of(context) == TextDirection.rtl,
              ),
            ),
          ),
        ),
        Positioned.fromRect(
          rect: place.ground,
          child: PageView.builder(
            controller: _pages,
            itemCount: _stops.length,
            onPageChanged: _arrive,
            itemBuilder: (context, i) =>
                _buildStop(place, _stops[i], discovery),
          ),
        ),
        Positioned.fromRect(
          rect: place.back,
          child: LogButton(
            size: place.back.width,
            icon: Icons.arrow_back_rounded,
            label: MaterialLocalizations.of(context).backButtonTooltip,
            onTap: () => Navigator.pop(context),
          ),
        ),
        Positioned.fromRect(
          rect: place.sign,
          child: Center(
            child: RepaintBoundary(
              child: PlankSign(widget.home.labelKey.tr(),
                  size: place.sign.height * .60, seed: 4),
            ),
          ),
        ),
        Positioned.fromRect(
          rect: place.count,
          child: RepaintBoundary(
            child: FoundCount(
                found: discovery.foundOf(animals), all: animals.length),
          ),
        ),
        if (_stops.length > 1)
          Positioned.fromRect(
            rect: place.dots,
            child: RepaintBoundary(
              child: WalkPrints(
                stops: _stops.length,
                current: _stop,
                height: place.dots.height,
              ),
            ),
          ),
        if (place.banner case final ad?)
          Positioned.fromRect(
              rect: ad, child: const BannerAdWidget(reserveSpace: true)),
      ],
      ),
    );
  }

  Widget _buildStop(HomeLayout place, Stop stop, DiscoveryProvider discovery) {
    final spots = place.spots(stop.animals.length);
    return Stack(
      children: [
        for (final (i, animal) in stop.animals.indexed)
          Positioned.fromRect(
            rect: spots[i].room.shift(-place.ground.topLeft),
            child: _buildResident(
                animal, spots[i], discovery.isFound(animal.index)),
          ),
      ],
    );
  }

  Widget _buildResident(Animal animal, Spot spot, bool found) {
    if (!_away) _model.show(animal.index, found: found);
    return Resident(
      animal: animal,
      found: found,
      model: _model,
      pictures: _pictures,
      near: spot.near,
      onTap: () => _open(animal),
    );
  }
}
