import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/coloring_page.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_breaks.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/services/sound_player.dart';
import 'package:animal_sounds_flutter/services/sound_traits.dart';
import 'package:animal_sounds_flutter/stage/animal_painter.dart';
import 'package:animal_sounds_flutter/stage/scene.dart';
import 'package:animal_sounds_flutter/stage/scene_painters.dart';
import 'package:animal_sounds_flutter/stage/stage_facts.dart';
import 'package:animal_sounds_flutter/stage/stage_layout.dart';
import 'package:animal_sounds_flutter/stage/stage_model.dart';
import 'package:animal_sounds_flutter/stage/stage_parts.dart';
import 'package:animal_sounds_flutter/stage/stage_picture.dart';
import 'package:animal_sounds_flutter/utils/system_bars.dart';
import 'package:animal_sounds_flutter/widgets/recorder_sheet.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

/// One animal in its landscape. The paw and the animal itself make it call;
/// it moves with its own voice. No ad is ever shown here: a small child taps
/// the paw again and again.
class StagePage extends StatefulWidget {
  const StagePage({super.key, required this.animal, this.animals});

  /// The animal shown first.
  final Animal animal;

  /// The animals the boards lead to, one after the other in a circle.
  /// Defaults to every animal.
  final List<Animal>? animals;

  @override
  State<StagePage> createState() => _StagePageState();
}

class _StagePageState extends State<StagePage>
    with SingleTickerProviderStateMixin {
  late final SoundPlayer _player = SoundPlayer(onPlayingChanged: _soundChanged);
  final StageModel _model = StageModel();
  final StagePicture _picture = StagePicture();
  late final Ticker _ticker = createTicker(_tick);
  Duration _lastTick = Duration.zero;

  late final List<Animal> _animals =
      widget.animals ?? AnimalRepository.animals;
  late Animal _animal = widget.animal;

  @override
  void initState() {
    super.initState();
    _ticker.start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdBreaks>().animalShown();
      _call();
    });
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
    _player.dispose();
    _picture.dispose();
    _model.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    _model.tick((now - _lastTick).inMicroseconds / 1e6);
    _lastTick = now;
  }

  /// Shows the animal and fetches its neighbours, so that a step to one of
  /// them has nothing to wait for.
  void _loadPictures() {
    _picture.load(_animal.imagePath, createLocalImageConfiguration(context));
    for (final step in const [1, -1]) {
      final animal = _neighbour(step);
      for (final path in {animal.imagePath, Scene.of(animal).picture}) {
        precacheImage(AssetImage(path), context, onError: (_, _) {});
      }
    }
  }

  Animal _neighbour(int step) {
    final place = _animals.indexWhere((a) => a.index == _animal.index);
    return _animals[(place + step) % _animals.length];
  }

  /// The answer to a tap: a hop at once, and the sound from its beginning.
  Future<void> _call() async {
    _model.hop();
    if (!_animal.hasSound) return _player.stop();
    final animal = _animal;
    // A tap into the call starts it again; that is still the same listen.
    final again = _model.calling;
    if (!await _player.play(animal.soundPath) || !mounted) return;
    _model.call(levelsOf(animal));
    if (again) return;
    AnalyticsService().soundPlayed(animal.name);
    _count(animal);
  }

  void _soundChanged(bool playing) {
    if (!playing) _model.hush();
  }

  /// Counts a listen for discovery, statistics, badges and challenges.
  void _count(Animal animal) {
    final discovery = context.read<DiscoveryProvider>();
    final achievements = context.read<AchievementProvider>();

    discovery.markSoundListened(animal.index);
    context.read<UsageStatsProvider>().incrementSoundsListened(animal.index);
    achievements.incrementProgress('first_sound', 1);
    achievements.incrementProgress('sound_explorer', 1);
    // "Listen to every animal" counts distinct animals, not listens.
    achievements.setProgress('sound_master', discovery.soundListenedCount);
    achievements.incrementProgress('repeat_listener', 1);
    achievements.incrementProgress('sound_marathon', 1);
    context
        .read<ChallengeProvider>()
        .recordEvent('listen', animalId: animal.index);
  }

  void _step(int step) {
    final next = _neighbour(step);
    if (next.index == _animal.index) return;
    _model.hush();
    setState(() => _animal = next);
    context.read<AdBreaks>().animalShown();
    _loadPictures();
    _call();
  }

  void _swipe(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    if (speed.abs() < 250) return;
    final ltr = Directionality.of(context) == TextDirection.ltr;
    _step((speed < 0) == ltr ? 1 : -1);
  }

  void _open(Widget page) {
    _player.stop();
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _record() async {
    await _player.stop();
    if (mounted) await showRecorderSheet(context, _animal);
  }

  /// The shortest of the three facts, for a child to be read aloud.
  String get _note {
    if (!_animal.hasSound) return 'sound_coming_soon'.tr();
    if (movementSounds.contains(_animal.name)) return 'movement_sound'.tr();
    return _animal.funFacts
        .map((fact) => fact.tr())
        .reduce((a, b) => b.length < a.length ? b : a);
  }

  @override
  Widget build(BuildContext context) => SystemBars(
        // The two with dark grass in front.
        onDark: const {Scene.forest, Scene.jungle}.contains(Scene.of(_animal)),
        child: Scaffold(
          body: LayoutBuilder(
            builder: (context, room) => _buildStage(
              StageLayout(
                room.biggest,
                MediaQuery.viewPaddingOf(context),
                boxOf(_animal),
                Directionality.of(context),
              ),
            ),
          ),
        ),
      );

  Widget _buildStage(StageLayout place) {
    final scene = Scene.of(_animal), name = _animal.name.tr();
    final words = MaterialLocalizations.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: _swipe,
      child: Stack(
        children: [
          Positioned.fill(child: RepaintBoundary(child: Backdrop(scene))),
          _painted(VoicePainter(model: _model, animal: place.animal)),
          _painted(AnimalPainter(
            model: _model,
            picture: _picture,
            box: boxOf(_animal),
            move: moveOf(_animal),
            scene: scene,
            place: place.animal,
          )),
          Positioned.fromRect(
            rect: place.animal,
            child: Semantics(
              button: true,
              label: name,
              onTap: _call,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTapDown: (_) => _call(),
              ),
            ),
          ),
          _painted(ForegroundPainter(
            model: _model,
            scene: scene,
            animal: place.animal,
            size: place.size,
          )),
          _at(place.name, PlankSign(name, size: place.name.height * .60)),
          if (place.fact case final room?)
            _at(room, StageNote(_note, height: room.height)),
          _at(
            place.back,
            LogButton(
              size: place.back.width,
              icon: Icons.arrow_back_rounded,
              label: words.backButtonTooltip,
              onTap: () => Navigator.pop(context),
            ),
          ),
          _at(place.heart, _buildHeart(place.heart.width)),
          for (final (i, tool) in _buildTools(place.tools.first.width).indexed)
            _at(place.tools[i], tool),
          if (_animals.length > 1) ...[
            _at(
              place.previous,
              NeighbourBoard(
                _neighbour(-1),
                end: PlankEnd.start,
                label: words.previousPageTooltip,
                onTap: () => _step(-1),
              ),
            ),
            _at(
              place.next,
              NeighbourBoard(
                _neighbour(1),
                end: PlankEnd.end,
                label: words.nextPageTooltip,
                onTap: () => _step(1),
              ),
            ),
          ],
          _at(
            place.paw,
            CallPaw(
              model: _model,
              onTap: _animal.hasSound ? _call : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _painted(CustomPainter painter) => Positioned.fill(
        child: IgnorePointer(
          child: RepaintBoundary(child: CustomPaint(painter: painter)),
        ),
      );

  Widget _at(Rect rect, Widget child) =>
      Positioned.fromRect(rect: rect, child: Center(child: child));

  Widget _buildHeart(double size) => Consumer<FavoritesProvider>(
        builder: (context, favorites, _) => LogButton(
          size: size,
          icon: favorites.isFavorite(_animal.index)
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          color: Tones.berry,
          label: 'favorites_title'.tr(),
          onTap: () => favorites.toggleFavorite(_animal.index),
        ),
      );

  List<Widget> _buildTools(double size) => [
        LogButton(
          size: size,
          icon: Icons.menu_book_rounded,
          color: Tones.leafDark,
          label: 'animal_info'.tr(),
          onTap: () => _open(AnimalInfoPage(animal: _animal)),
        ),
        LogButton(
          size: size,
          icon: Icons.palette_rounded,
          color: Tones.berry,
          label: 'coloring'.tr(),
          onTap: () => _open(ColoringPage(animal: _animal)),
        ),
        // The recorder compares the child's voice with the animal's sound.
        if (_animal.hasSound)
          LogButton(
            size: size,
            icon: Icons.mic_rounded,
            color: Tones.pawDark,
            label: 'you_try'.tr(),
            onTap: _record,
          ),
      ];
}
