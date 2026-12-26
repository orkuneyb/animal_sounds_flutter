import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/front/calling_picture.dart';
import 'package:animal_sounds_flutter/front/filled_animal.dart';
import 'package:animal_sounds_flutter/front/round_card.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/paint/pale_picture.dart';
import 'package:animal_sounds_flutter/paint/reveal_model.dart';
import 'package:animal_sounds_flutter/paint/reveal_painter.dart';
import 'package:animal_sounds_flutter/pages/coloring_page.dart';
import 'package:animal_sounds_flutter/providers/coloring_provider.dart';
import 'package:animal_sounds_flutter/providers/listening.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_breaks.dart';
import 'package:animal_sounds_flutter/services/sound_player.dart';
import 'package:animal_sounds_flutter/stage/scene.dart';
import 'package:animal_sounds_flutter/stage/stage_facts.dart';
import 'package:animal_sounds_flutter/stage/stage_model.dart';
import 'package:animal_sounds_flutter/stage/stage_parts.dart';
import 'package:animal_sounds_flutter/stage/stage_picture.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

/// An animal waits pale and grey, and a thick brush brings its own colours
/// out. Nothing can go wrong here: there is no colour to choose, nothing to
/// save and no paint beside the animal. Once most of it is open the rest
/// opens by itself, the animal calls, and the next one can be painted.
class PaintPage extends StatefulWidget {
  const PaintPage({super.key, required this.animal});

  final Animal animal;

  @override
  State<PaintPage> createState() => _PaintPageState();
}

class _PaintPageState extends State<PaintPage> with TickerProviderStateMixin {
  late Animal _animal = widget.animal;
  final StagePicture _picture = StagePicture();
  RevealModel _paint = RevealModel();

  /// What the [_paint] was made for.
  ui.Image? _learned;

  /// Opens what the brush left.
  late final AnimationController _rest = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));

  late final SoundPlayer _player =
      SoundPlayer(onPlayingChanged: (playing) => playing ? null : _call.hush());
  final StageModel _call = StageModel();
  late final Ticker _ticker = createTicker(_tick);
  Duration _lastTick = Duration.zero;

  /// Where each finger was last. A small child paints with the whole hand.
  final Map<int, Offset> _fingers = {};

  bool _finished = false;

  /// Runs once the animal has called, and from anew while a hand still rests
  /// or paints on the sheet: the large button must not come up under it.
  Timer? _quiet;
  int _hands = 0;
  static const Duration _rested = Duration(milliseconds: 900);

  /// Counts the paintings; what the end of an older one waits for is over.
  int _turn = 0;

  /// The large button that leads on; it comes when the animal has called.
  bool _goesOn = false;

  @override
  void initState() {
    super.initState();
    _picture.addListener(_pictureCame);
    if (_animal.hasSound) SoundPlayer.prepare(_animal.soundPath);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _call.calm = MediaQuery.disableAnimationsOf(context);
    _picture.load(_animal.imagePath, createLocalImageConfiguration(context));
  }

  @override
  void dispose() {
    _quiet?.cancel();
    _ticker.dispose();
    _player.dispose();
    _picture.dispose();
    _paint.dispose();
    _rest.dispose();
    _call.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    _call.tick((now - _lastTick).inMicroseconds / 1e6);
    _lastTick = now;
  }

  Future<void> _pictureCame() async {
    final picture = _picture.image;
    setState(() {});
    if (picture == null || picture == _learned) return;
    _learned = picture;
    await _paint.learn(picture);
  }

  // -------------------------------------------------------------------------
  // The brush
  // -------------------------------------------------------------------------

  /// A finger comes down [at] this place of the picture.
  void _down(int finger, Offset at) {
    if (_finished || _picture.image == null) return;
    // It appears once the animal is painted, and must be there by then.
    if (!_paint.touched) {
      precacheImage(AssetImage(Scene.of(_animal).picture), context,
          onError: (_, _) {});
    }
    _fingers[finger] = at;
    _brush(at, at);
  }

  void _move(int finger, Offset to) {
    final from = _fingers[finger];
    if (from == null || _finished) return;
    _fingers[finger] = to;
    _brush(from, to);
  }

  void _brush(Offset from, Offset to) {
    _paint.paint(from, to);
    if (_paint.share >= RevealModel.enough) _finish();
  }

  void _up(PointerEvent event) {
    if (_hands > 0) _hands--;
    if (_quiet?.isActive ?? false) _awaitRest();
    _fingers.remove(event.pointer);
    if (_fingers.isEmpty && !_finished) _paint.lift();
  }

  // -------------------------------------------------------------------------
  // The end
  // -------------------------------------------------------------------------

  Future<void> _finish() async {
    setState(() => _finished = true);
    final turn = _turn;
    bool over() => !mounted || turn != _turn;
    _fingers.clear();
    final animal = _animal, picture = _picture.image!.clone();
    context.read<AdBreaks>().paintingFinished();
    unawaited(_save(picture, animal));
    if (_call.calm) {
      _rest.value = 1;
    } else {
      await _rest.forward(from: 0).orCancel.catchError((Object _) {});
    }
    if (over()) return;
    setState(() {});
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
    _call.hop();
    if (animal.hasSound && await _player.play(animal.soundPath)) {
      if (over()) return;
      _call.call(levelsOf(animal));
      if (mounted) countListen(context, animal);
    }
    _awaitRest();
  }

  void _awaitRest() {
    _quiet?.cancel();
    _quiet = Timer(_rested, () {
      if (_hands > 0) return _awaitRest();
      if (_finished) setState(() => _goesOn = true);
    });
  }

  /// The landscape [animal] lives in, or null if it cannot be opened.
  Future<ui.Image?> _landscapeOf(Animal animal) {
    final loaded = Completer<ui.Image?>();
    final stream = AssetImage(Scene.of(animal).picture)
        .resolve(createLocalImageConfiguration(context));
    late final ImageStreamListener listener;
    void end(ui.Image? image) {
      stream.removeListener(listener);
      if (!loaded.isCompleted) loaded.complete(image);
    }

    listener = ImageStreamListener((info, _) {
      final image = info.image.clone();
      info.dispose();
      end(image);
    }, onError: (_, _) => end(null));
    stream.addListener(listener);
    return loaded.future;
  }

  Future<void> _save(ui.Image picture, Animal animal) async {
    final gallery = context.read<ColoringProvider>();
    ui.Image? landscape;
    try {
      landscape = await _landscapeOf(animal);
      final painting = await paintingOf(picture, landscape: landscape);
      final png = await painting.toByteData(format: ui.ImageByteFormat.png);
      painting.dispose();
      if (png != null) {
        await gallery.keepOnce(png.buffer.asUint8List(), animal.name);
      }
    } catch (error) {
      debugPrint('The painting could not be kept: $error');
    } finally {
      picture.dispose();
      landscape?.dispose();
    }
  }

  void _again() {
    _turn++;
    _quiet?.cancel();
    _player.stop();
    _paint.restart();
    _rest.value = 0;
    setState(() => _finished = _goesOn = false);
  }

  /// The next animal without a painting, or simply the next one once all have
  /// theirs.
  Animal get _next {
    final animals = AnimalRepository.familiarFirst;
    final painted = context.read<ColoringProvider>().paintedAnimals;
    final here = animals.indexOf(_animal);
    for (var i = 1; i < animals.length; i++) {
      final animal = animals[(here + i) % animals.length];
      if (!painted.contains(animal.name)) return animal;
    }
    return animals[(here + 1) % animals.length];
  }

  void _goOn(Animal next) {
    breakThen(context, () {
      if (!mounted) return;
      _turn++;
      _player.stop();
      _rest.value = 0;
      final old = _paint;
      setState(() {
        _animal = next;
        _paint = RevealModel();
        _learned = null;
        _finished = _goesOn = false;
      });
      old.dispose();
      if (next.hasSound) SoundPlayer.prepare(next.soundPath);
      _picture.load(next.imagePath, createLocalImageConfiguration(context));
    });
  }

  void _paintFreely() {
    _player.stop();
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => ColoringPage(animal: _animal)),
    );
  }

  // -------------------------------------------------------------------------
  // The page
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) => Scaffold(
        body: KraftPaper(
          child: SafeArea(
            child: Column(
              children: [
                _buildTools(),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, room) => _buildCanvas(room.biggest),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  /// The animal is painted, and where it lives comes up behind it.
  Widget _buildLandscape() => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 1500),
        curve: Curves.easeIn,
        builder: (context, shown, child) =>
            Opacity(opacity: shown, child: child),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Backdrop(Scene.of(_animal)),
        ),
      );

  Widget _buildTools() => Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Row(
          children: [
            _Tool(
              icon: Icons.arrow_back_rounded,
              label: MaterialLocalizations.of(context).backButtonTooltip,
              ground: Tones.heartwood,
              onTap: () => Navigator.maybePop(context),
            ),
            const Spacer(),
            _Tool(
              icon: Icons.refresh_rounded,
              label: 'paint_again'.tr(),
              ground: const Color(0xFFBFE3F2),
              onTap: _again,
            ),
            const SizedBox(width: Touch.gap),
            _RainbowPencil(onTap: _paintFreely),
          ],
        ),
      );

  Widget _buildCanvas(Size room) {
    // The square picture may reach over the sheet, the animal may not. Larger
    // than this it would look too soft.
    final box = boxOf(_animal);
    final side = max(
        0.0,
        min(min((room.width - 44) / box.width, (room.height - 40) / box.height),
            1.3 * min(room.width, room.height)));
    final corner = Offset(room.width / 2 - side * box.middle,
        (room.height - 12 - side * (box.top + box.bottom)) / 2);
    final picture = _picture.image;
    final next = _goesOn ? _next : null;
    return Stack(
      children: [
        Positioned.fill(
          left: 10,
          right: 10,
          bottom: 12,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: Touch.shadow,
            ),
            child: _finished ? _buildLandscape() : null,
          ),
        ),
        Positioned(
          left: corner.dx,
          top: corner.dy,
          child: Semantics(
            image: true,
            label: _animal.name.tr(),
            child: SizedBox.square(
              dimension: side,
              child: _finished && _rest.isCompleted
                  ? CallingPicture(
                      model: _call,
                      child:
                          Image.asset(_animal.imagePath, fit: BoxFit.fill),
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        RepaintBoundary(
                          child: PalePicture(_animal.imagePath,
                              shownWidth: side),
                        ),
                        if (picture != null)
                          RepaintBoundary(
                            child: CustomPaint(
                              painter:
                                  RevealPainter(model: _paint, rest: _rest),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ),
        // The whole sheet takes the brush: a line that begins beside the
        // animal goes on over it.
        Positioned.fill(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              _hands++;
              if (_quiet?.isActive ?? false) _awaitRest();
              _down(event.pointer, (event.localPosition - corner) / side);
            },
            onPointerMove: (event) =>
                _move(event.pointer, (event.localPosition - corner) / side),
            onPointerUp: _up,
            onPointerCancel: _up,
          ),
        ),
        if (next != null)
          PositionedDirectional(
            end: 22,
            bottom: 26,
            child: _NextAnimal(animal: next, onTap: () => _goOn(next)),
          ),
      ],
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({
    required this.icon,
    required this.label,
    required this.ground,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color ground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        semanticLabel: label,
        onTap: onTap,
        child: SizedBox.square(
          dimension: Touch.least,
          child: TouchFrame.round(
            ground: ground,
            rim: 4,
            child: Icon(icon, size: 36, color: Tones.bark),
          ),
        ),
      );
}

/// Leads to the free painting with all its colours.
class _RainbowPencil extends StatelessWidget {
  const _RainbowPencil({required this.onTap});

  final VoidCallback onTap;

  static const _colors = [
    Color(0xFFE53935), Color(0xFFFB8C00), Color(0xFFFDD835), //
    Color(0xFF43A047), Color(0xFF1E88E5), Color(0xFF8E24AA),
  ];

  @override
  Widget build(BuildContext context) => Pressable(
        semanticLabel: 'paint_free'.tr(),
        onTap: onTap,
        child: SizedBox.square(
          dimension: Touch.least,
          child: TouchFrame.round(
            ground: Colors.white,
            rim: 4,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                    colors: [..._colors, Color(0xFFE53935)]),
              ),
              child: Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: Colors.white),
                  child: const Icon(Icons.edit_rounded,
                      size: 28, color: Tones.bark),
                ),
              ),
            ),
          ),
        ),
      );
}

/// The one thing to do once an animal is painted: large, and with the picture
/// of the one that waits.
class _NextAnimal extends StatelessWidget {
  const _NextAnimal({required this.animal, required this.onTap});

  final Animal animal;
  final VoidCallback onTap;

  static const double _side = 112;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 500),
        curve: Curves.elasticOut,
        builder: (context, grown, child) =>
            Transform.scale(scale: grown, child: child),
        child: Pressable(
          semanticLabel: '${'next_animal'.tr()}: ${animal.name.tr()}',
          onTap: onTap,
          child: SizedBox(
            width: _side * 1.35,
            height: _side,
            child: TouchFrame(
              ground: Scene.of(animal).look.ground,
              radius: 28,
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: FilledAnimal(animal, pale: true),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded,
                      size: 44, color: Colors.white),
                  const SizedBox(width: 6),
                ],
              ),
            ),
          ),
        ),
      );
}
