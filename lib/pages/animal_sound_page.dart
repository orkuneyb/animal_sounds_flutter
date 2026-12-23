import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/coloring_page.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:animal_sounds_flutter/services/sound_player.dart';
import 'package:animal_sounds_flutter/services/sound_traits.dart';
import 'package:animal_sounds_flutter/utils/colors/colors.dart';
import 'package:animal_sounds_flutter/utils/shared_preferences/sp_manager.dart';
import 'package:animal_sounds_flutter/utils/styles.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:animal_sounds_flutter/widgets/voice_recorder_widget.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// One animal, full screen: a big picture, a big play button, and arrows to
/// the previous and next animal. Everything a small child needs is one tap.
class AnimalSoundPage extends StatefulWidget {
  const AnimalSoundPage({super.key, required this.animal, this.animals});

  /// The animal shown first.
  final Animal animal;

  /// The list the arrows step through (the group the child was browsing).
  /// Defaults to every animal.
  final List<Animal>? animals;

  @override
  State<AnimalSoundPage> createState() => _AnimalSoundPageState();
}

class _AnimalSoundPageState extends State<AnimalSoundPage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final SoundPlayer _player =
      SoundPlayer(onPlayingChanged: _showPlaying);
  final AdService _adService = AdService();

  late final List<Animal> _animals =
      widget.animals ?? AnimalRepository.animals;
  late Animal _animal = widget.animal;

  bool _isPlaying = false;

  /// True from asking for the full-screen ad until it is gone; no sound may
  /// start in between.
  bool _adOpen = false;

  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _adService.createInterstitialAd();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startVisit());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _player.dispose();
    _bounce.dispose();
    _wave.dispose();
    super.dispose();
  }

  /// Plays the animal's sound, after a full-screen ad every 15th time this
  /// page is opened from a list.
  Future<void> _startVisit() async {
    final count = await SPManager.getSoundPlayCount() + 1;
    final adDue = count >= 15;
    await SPManager.setSoundPlayCount(adDue ? 0 : count);
    if (!mounted) return;
    if (!adDue) return _play();
    _adOpen = true;
    _adService.showInterstitialAd(onAdClosed: () {
      // The ad may say it closed just before the app is in front again; the
      // resumed state below then goes on.
      final state = WidgetsBinding.instance.lifecycleState;
      if (state == null || state == AppLifecycleState.resumed) _playAfterAd();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _playAfterAd();
  }

  void _playAfterAd() {
    if (!_adOpen || !mounted) return;
    _adOpen = false;
    _play();
  }

  /// Tracks a play across discovery, usage stats, badges and challenges.
  void _trackPlay(Animal animal) {
    final discovery = context.read<DiscoveryProvider>();
    final achievements = context.read<AchievementProvider>();

    discovery.markSoundListened(animal.index);
    context.read<UsageStatsProvider>().incrementSoundsListened(animal.index);
    achievements.incrementProgress('first_sound', 1);
    achievements.incrementProgress('sound_explorer', 1);
    // "Listen to every animal" counts distinct animals, not plays.
    achievements.setProgress('sound_master', discovery.soundListenedCount);
    achievements.incrementProgress('repeat_listener', 1);
    achievements.incrementProgress('sound_marathon', 1);
    context
        .read<ChallengeProvider>()
        .recordEvent('listen', animalId: animal.index);
  }

  void _showPlaying(bool playing) {
    if (!mounted) return;
    setState(() => _isPlaying = playing);
    if (playing) {
      _bounce.repeat(reverse: true);
      _wave.repeat();
    } else {
      _bounce.animateTo(0, duration: const Duration(milliseconds: 250));
      _wave.stop();
    }
  }

  Future<void> _play() async {
    // Nothing to play yet: stay silent rather than play another animal.
    if (!_animal.hasSound) return _player.stop();
    if (_adOpen) return;
    final animal = _animal;
    if (!await _player.play(animal.soundPath) || !mounted) return;
    AnalyticsService().soundPlayed(animal.name);
    _trackPlay(animal);
  }

  Future<void> _togglePlay() => _isPlaying ? _player.stop() : _play();

  void _step(int delta) {
    final position = _animals.indexWhere((a) => a.index == _animal.index);
    final next = _animals[(position + delta) % _animals.length];
    if (next.index == _animal.index) return;
    // No full-screen ad here: it would open under a finger mid-tap.
    setState(() => _animal = next);
    _play();
  }

  Future<void> _openRecorder() async {
    await _player.stop();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
          // The recorder would otherwise stretch over the whole screen.
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 440),
            child: SingleChildScrollView(
              child: VoiceRecorderWidget(
                animalSoundPath: _animal.soundPath,
                animalName: _animal.name.tr(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _open(Widget page) {
    _player.stop();
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        color: _animal.color,
        child: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              if (velocity.abs() < 250) return;
              final towardsNext =
                  (velocity < 0) == (Directionality.of(context) == ui.TextDirection.ltr);
              _step(towardsNext ? 1 : -1);
            },
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(child: _buildAnimal()),
                // No sound yet: keep the layout, show no sound wave.
                if (_animal.hasSound) _buildWave() else const SizedBox(height: 30),
                const SizedBox(height: 12),
                _buildControls(),
                const SizedBox(height: 20),
                _buildActions(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _RoundButton(
            icon: Icons.arrow_back_rounded,
            label: MaterialLocalizations.of(context).backButtonTooltip,
            onTap: () => Navigator.pop(context),
          ),
          Consumer<FavoritesProvider>(
            builder: (context, favorites, _) {
              final isFavorite = favorites.isFavorite(_animal.index);
              return _RoundButton(
                icon: isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                iconColor: isFavorite ? const Color(0xFFE5484D) : AppColors.ink,
                label: 'favorites_title'.tr(),
                onTap: () => favorites.toggleFavorite(_animal.index),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAnimal() {
    return Pressable(
      onTap: _togglePlay,
      semanticLabel: _animal.name.tr(),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: Column(
          key: ValueKey(_animal.index),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 1, end: 1.06).animate(
                    CurvedAnimation(parent: _bounce, curve: Curves.easeInOut),
                  ),
                  child: Hero(
                    tag: 'animal_image_${_animal.index}',
                    child: Image.asset(_animal.imagePath),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _animal.name.tr(),
                  maxLines: 1,
                  style: AppTextStyles.headingLarge.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w900,
                    fontSize: 40,
                  ),
                ),
              ),
            ),
            if (!_animal.hasSound || movementSounds.contains(_animal.name))
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Text(
                  (_animal.hasSound ? 'movement_sound' : 'sound_coming_soon')
                      .tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.inkSoft,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWave() {
    return AnimatedBuilder(
      animation: _wave,
      builder: (context, _) {
        return SizedBox(
          height: 30,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(7, (i) {
              final phase = i * 0.18 + _wave.value;
              final height = _isPlaying
                  ? 8.0 + 20.0 * ((math.sin(phase * 2 * math.pi) + 1) / 2)
                  : 6.0;
              return AnimatedContainer(
                duration: Duration(milliseconds: _isPlaying ? 100 : 300),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: 6,
                height: height,
                decoration: BoxDecoration(
                  color: AppColors.ink.withValues(alpha: _isPlaying ? 0.7 : 0.2),
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
        );
      },
    );
  }

  Widget _buildControls() {
    final showArrows = _animals.length > 1;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (showArrows)
          _RoundButton(
            icon: Icons.chevron_left_rounded,
            size: 60,
            iconSize: 36,
            label: MaterialLocalizations.of(context).previousPageTooltip,
            onTap: () => _step(-1),
          ),
        const SizedBox(width: 22),
        if (_animal.hasSound)
          Pressable(
            onTap: _togglePlay,
            semanticLabel: 'play_sound'.tr(),
            child: Container(
              width: 104,
              height: 104,
              decoration: const BoxDecoration(
                color: AppColors.pop,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                size: 60,
                color: Colors.white,
              ),
            ),
          )
        else
          // The sound is not added yet: a quiet, untappable button.
          Semantics(
            label: 'sound_coming_soon'.tr(),
            child: Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.7),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.volume_off_rounded,
                size: 48,
                color: AppColors.inkSoft,
              ),
            ),
          ),
        const SizedBox(width: 22),
        if (showArrows)
          _RoundButton(
            icon: Icons.chevron_right_rounded,
            size: 60,
            iconSize: 36,
            label: MaterialLocalizations.of(context).nextPageTooltip,
            onTap: () => _step(1),
          ),
      ],
    );
  }

  Widget _buildActions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _RoundButton(
          icon: Icons.menu_book_rounded,
          size: 64,
          iconSize: 30,
          label: 'animal_info'.tr(),
          onTap: () => _open(AnimalInfoPage(animal: _animal)),
        ),
        const SizedBox(width: 18),
        _RoundButton(
          icon: Icons.palette_rounded,
          size: 64,
          iconSize: 30,
          label: 'coloring'.tr(),
          onTap: () => _open(ColoringPage(animal: _animal)),
        ),
        // The recorder compares the child's voice with the animal's sound.
        if (_animal.hasSound) const SizedBox(width: 18),
        if (_animal.hasSound)
        _RoundButton(
          icon: Icons.mic_rounded,
          size: 64,
          iconSize: 30,
          label: 'you_try'.tr(),
          onTap: _openRecorder,
        ),
      ],
    );
  }
}

/// White round icon button with a screen-reader label.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = 52,
    this.iconSize = 26,
    this.iconColor = AppColors.ink,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: iconSize, color: iconColor),
      ),
    );
  }
}
