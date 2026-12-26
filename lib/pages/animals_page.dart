import 'dart:async';

import 'package:animal_sounds_flutter/front/animal_card.dart';
import 'package:animal_sounds_flutter/front/front_banner.dart';
import 'package:animal_sounds_flutter/front/group_row.dart';
import 'package:animal_sounds_flutter/front/hand_hint.dart';
import 'package:animal_sounds_flutter/front/round_card.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/gear_page.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/providers/listening.dart';
import 'package:animal_sounds_flutter/providers/settings_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_breaks.dart';
import 'package:animal_sounds_flutter/services/name_reader.dart';
import 'package:animal_sounds_flutter/services/sound_player.dart';
import 'package:animal_sounds_flutter/stage/stage_facts.dart';
import 'package:animal_sounds_flutter/stage/stage_model.dart';
import 'package:animal_sounds_flutter/utils/open_page.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The first thing a child sees: all animals as large cards. A tap makes one
/// call, and nothing else happens. The page never changes under the finger.
class AnimalsPage extends StatefulWidget {
  const AnimalsPage({super.key});

  /// So long nobody may have touched the page before a round ends.
  static const Duration quiet = Duration(seconds: 1);

  /// So long after the last touch of a card its button to the stage is still
  /// taken for the card: a small child taps the same place again and again.
  static const Duration drumming = Duration(milliseconds: 1500);

  /// Kept once the hand has shown what to do.
  static const String handSeenKey = 'home_hand_seen';

  @override
  State<AnimalsPage> createState() => _AnimalsPageState();
}

class _AnimalsPageState extends State<AnimalsPage>
    with SingleTickerProviderStateMixin {
  late final SoundPlayer _player = SoundPlayer(onPlayingChanged: _soundChanged);
  final NameReader _reader = NameReader();
  final StageModel _model = StageModel();
  late final Ticker _ticker = createTicker(_tick);
  Duration _lastTick = Duration.zero;

  AnimalGroup? _group;

  /// The animal that was called last.
  Animal? _open;

  /// Counts the calls; what an older one still waits for is over.
  int _call = 0;

  /// The animals heard in this round, the last one first.
  final List<Animal> _heard = [];

  int _fingers = 0;

  /// Runs after a call is over, and from anew with every touch.
  Timer? _quiet;

  /// The call is over, but a finger still rests on the page.
  bool _waits = false;

  /// Runs while a tap on the button to the stage still means the card.
  Timer? _drum;
  bool _hand = false;

  @override
  void initState() {
    super.initState();
    _group = PageStorage.maybeOf(context)
        ?.readState(context, identifier: 'group') as AnimalGroup?;
    _showHand();
    // It reads the saved choices when it is first asked for.
    context.read<SettingsProvider>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _model.calm = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _quiet?.cancel();
    _drum?.cancel();
    _ticker.dispose();
    _reader.dispose();
    _player.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _showHand() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || (prefs.getBool(AnimalsPage.handSeenKey) ?? false)) return;
    setState(() => _hand = true);
  }

  Future<void> _dropHand() async {
    setState(() => _hand = false);
    (await SharedPreferences.getInstance())
        .setBool(AnimalsPage.handSeenKey, true);
  }

  // -------------------------------------------------------------------------
  // The call of an animal
  // -------------------------------------------------------------------------

  /// Runs only while something moves.
  void _tick(Duration now) {
    _model.tick((now - _lastTick).inMicroseconds / 1e6);
    _lastTick = now;
    final moves = _model.calling || _model.lift > 0 || _model.level > .01;
    if (!moves) _ticker.stop();
  }

  void _move() {
    if (_ticker.isActive) return;
    _lastTick = Duration.zero;
    _ticker.start();
  }

  void _soundChanged(bool playing) {
    if (!playing) _model.hush();
  }

  Future<void> _callOut(Animal animal) async {
    final breaks = context.read<AdBreaks>();
    if (breaks.adOpens) return;
    final call = ++_call;
    _waits = false;
    _quiet?.cancel();
    _reader.stop();
    _drum?.cancel();
    _drum = Timer(AnimalsPage.drumming, () {});
    // A tap into the call starts it again; that is still the same listen.
    final again = _model.calling && _open == animal;
    if (_hand) _dropHand();
    if (_open != animal) setState(() => _open = animal);
    _model.hop();
    _move();
    if (animal.hasSound) {
      if (!await _player.play(animal.soundPath)) return;
      if (!mounted || call != _call) return;
      _model.call(levelsOf(animal));
      _move();
      breaks.soundStarted(animal.index);
      _heard
        ..remove(animal)
        ..insert(0, animal);
      if (!again) countListen(context, animal);
      if (!await _player.ended || !mounted || call != _call) return;
    }
    if (context.read<SettingsProvider>().readNames) {
      await _reader.read(animal.name.tr(), context.locale.languageCode);
      if (!mounted || call != _call) return;
    }
    _awaitQuiet();
  }

  /// Waits for a moment without a touch: an ad must never open under a finger.
  void _awaitQuiet() {
    _waits = false;
    _quiet?.cancel();
    _quiet = Timer(AnimalsPage.quiet, _offerRoundEnd);
  }

  void _offerRoundEnd() {
    if (_fingers > 0) {
      _waits = true;
      return;
    }
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    if (!context.read<AdBreaks>().roundOver) return;
    _call++;
    final heard = [..._heard];
    _heard.clear();
    endRound(context, heard);
  }

  bool _enterStage(Animal animal, List<Animal> animals) {
    // The finger that drums on the card means the card.
    if (_drum?.isActive ?? false) {
      _callOut(animal);
      return false;
    }
    _hush();
    openPage(context, StagePage(animal: animal, animals: animals),
        thenBreak: true);
    return true;
  }

  void _hush() {
    _call++;
    _waits = false;
    _quiet?.cancel();
    _reader.stop();
    _player.stop();
  }

  void _openForParents(Widget page) {
    _hush();
    openPage(context, page);
  }

  void _choose(AnimalGroup? group) {
    if (group == _group) return;
    _hush();
    PageStorage.maybeOf(context)
        ?.writeState(context, group, identifier: 'group');
    setState(() {
      _group = group;
      _open = null;
    });
  }

  // -------------------------------------------------------------------------
  // The page
  // -------------------------------------------------------------------------

  void _touched(PointerEvent event) {
    if (_waits || (_quiet?.isActive ?? false)) _awaitQuiet();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context), low = size.height < 480;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        _fingers++;
        _touched(event);
      },
      onPointerMove: _touched,
      onPointerUp: _letGo,
      onPointerCancel: _letGo,
      child: Scaffold(
        body: KraftPaper(
          child: SafeArea(
            bottom: false,
            child: Stirring(
              resting: () => _player.isPlaying || _fingers > 0,
              child: Column(
                children: [
                  const TopBanner(),
                  GroupRow(
                    chosen: _group,
                    side: low
                        ? Touch.least
                        : (size.shortestSide * .13).clamp(Touch.least, 96),
                    onChosen: _choose,
                    // Behind the last group, where only a grown-up looks.
                    last: ParentButton(
                      icon: Icons.search_rounded,
                      label: MaterialLocalizations.of(context).searchFieldLabel,
                      onTap: () => _openForParents(const AnimalListPage()),
                    ),
                    end: ParentButton(
                      icon: Icons.settings_rounded,
                      label: 'settings'.tr(),
                      onTap: () => _openForParents(const GearPage()),
                    ),
                  ),
                  Expanded(child: _buildCards()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _letGo(PointerEvent event) {
    if (_fingers > 0) _fingers--;
    _touched(event);
  }

  Widget _buildCards() {
    final animals = [
      for (final animal in AnimalRepository.familiarFirst)
        if (_group == null || animal.group == _group) animal,
    ];
    return LayoutBuilder(
      builder: (context, room) {
        const edge = 14.0, gap = Touch.gap + 2;
        final columns = (room.maxWidth / 180).floor().clamp(2, 7);
        final wide =
            (room.maxWidth - 2 * edge - (columns - 1) * gap) / columns;
        return Stack(
          children: [
            GridView.builder(
              // Another group begins at its top; the same one is found where
              // it was left, also after a visit to another place.
              key: PageStorageKey('animals ${_group?.name}'),
              padding: EdgeInsets.fromLTRB(
                  edge, 8, edge, 20 + MediaQuery.paddingOf(context).bottom),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                childAspectRatio: .90,
                crossAxisSpacing: gap,
                mainAxisSpacing: gap,
              ),
              itemCount: animals.length,
              itemBuilder: (context, i) => AnimalCard(
                key: ValueKey(animals[i].index),
                animal: animals[i],
                open: _open == animals[i],
                model: _model,
                onTap: () => _callOut(animals[i]),
                onStage: () => _enterStage(animals[i], animals),
              ),
            ),
            if (_hand && ModalRoute.isCurrentOf(context) != false)
              PositionedDirectional(
                start: edge + wide * .5 - 63,
                top: 8 + wide / .90 * .5 - 63,
                child: const HandHint(),
              ),
          ],
        );
      },
    );
  }
}
