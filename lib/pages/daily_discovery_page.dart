import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/nature/board_button.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/paw.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/providers/daily_provider.dart';
import 'package:animal_sounds_flutter/services/sound_player.dart';
import 'package:animal_sounds_flutter/services/sound_stopper.dart';
import 'package:animal_sounds_flutter/stage/animal_photo.dart';
import 'package:animal_sounds_flutter/today/week_prints.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:animal_sounds_flutter/widgets/whole_words.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';

/// The animal of today: its photo, its sound, a fact about it and the button
/// that ticks the day off.
class DailyDiscoveryPage extends StatefulWidget {
  const DailyDiscoveryPage({super.key});

  @override
  State<DailyDiscoveryPage> createState() => _DailyDiscoveryPageState();
}

class _DailyDiscoveryPageState extends State<DailyDiscoveryPage>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;

  late final SoundPlayer _sound = SoundPlayer(
    onPlayingChanged: (playing) {
      if (mounted) setState(() => _isPlayingSound = playing);
    },
  );
  final FlutterTts _tts = FlutterTts();
  bool _isPlayingSound = false;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.elasticOut,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
    );

    _entranceController.forward();

    // However the speech ends, the button goes back. Being stopped is not
    // listed: _stopSpeech has then put it back already.
    _tts.setCompletionHandler(_speechEnded);
    _tts.setErrorHandler((_) => _speechEnded());
    SoundStopper.add(_stopSpeech);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _sound.dispose();
    SoundStopper.remove(_stopSpeech);
    _tts.stop();
    super.dispose();
  }

  /// Plays the animal's sound; the fact being read aloud stops first.
  Future<void> _playSound(String soundPath) async {
    if (_isPlayingSound) return;
    await _stopSpeech();
    // Reading was asked for again in the meantime.
    if (_isSpeaking) return;
    await _sound.play(soundPath);
  }

  /// Reads the fact aloud, or stops reading; the animal's sound stops first.
  Future<void> _speakFact(String text) async {
    if (_isSpeaking) return _stopSpeech();
    final language = Localizations.localeOf(context).languageCode;
    setState(() => _isSpeaking = true);
    await _sound.stop();
    // Left, sent to the background or tapped again in the meantime.
    if (!mounted || !_isSpeaking) return;
    try {
      await _tts.setLanguage(language);
      if (!mounted || !_isSpeaking) return;
      await _tts.speak(text.tr());
    } catch (_) {
      // No speech engine on this device.
      _speechEnded();
    }
  }

  Future<void> _stopSpeech() async {
    if (!_isSpeaking) return;
    _speechEnded();
    try {
      await _tts.stop();
    } catch (_) {
      // Nothing was being said.
    }
  }

  void _speechEnded() {
    if (mounted && _isSpeaking) setState(() => _isSpeaking = false);
  }

  @override
  Widget build(BuildContext context) {
    final daily = context.watch<DailyProvider>();
    final animal = daily.getDailyAnimal();
    final fact = daily.getDailyFunFact();
    return PaperPage(
      title: 'daily_discovery'.tr(),
      child: PaperScroll(
        width: 480,
        children: [
          FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Center(
                child: ConstrainedBox(
                  // On a low screen more than the photo is to be seen.
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).height * .62),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: animal.hasSound
                        ? Pressable(
                            semanticLabel: 'play_sound'.tr(),
                            onTap: () => _playSound(animal.soundPath),
                            child: _buildPhoto(animal),
                          )
                        : _buildPhoto(animal),
                  ),
                ),
              ),
            ),
          ),
          if (animal.hasSound) ...[
            const SizedBox(height: 20),
            BoardButton(
              label: 'play_sound'.tr(),
              leading: PawFace(
                size: 30,
                icon: _isPlayingSound
                    ? Icons.volume_up_rounded
                    : Icons.play_arrow_rounded,
              ),
              wood: Wood.plain,
              onTap: () => _playSound(animal.soundPath),
            ),
          ],
          if (fact.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildFact(fact),
          ],
          const SizedBox(height: 20),
          daily.isTodayCompleted
              ? _buildDone(daily.currentStreak)
              : BoardButton(
                  label: 'i_learned_today'.tr(),
                  icon: Icons.check_circle_rounded,
                  onTap: daily.completeDailyDiscovery,
                ),
          const SizedBox(height: 22),
          WeekPrints(daily, evenNone: true),
        ],
      ),
    );
  }

  Widget _buildPhoto(Animal animal) => PhotoPrint(
        animal,
        below: [
          Text(
            'animal_of_the_day'.tr(),
            textAlign: TextAlign.center,
            style: inkText(14, color: KraftPaper.ink),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(animal.name.tr(), style: inkText(28)),
          ),
        ],
      );

  Widget _buildFact(String fact) => PaperSheet(
        seed: 4,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lightbulb_rounded,
                    color: Tones.pawDark, size: 26),
                const SizedBox(width: 8),
                Expanded(
                  child:
                      WholeWords('todays_fun_fact'.tr(), style: inkText(18)),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'listen_fact'.tr(),
                  excludeFromSemantics: true,
                  child: LogButton(
                    size: Touch.least,
                    icon: _isSpeaking
                        ? Icons.stop_circle_rounded
                        : Icons.volume_up_rounded,
                    color: Tones.pawDark,
                    label: 'listen_fact'.tr(),
                    onTap: () => _speakFact(fact),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(fact.tr(), style: readText(17)),
          ],
        ),
      );

  Widget _buildDone(int streak) => PaperTile(
        edge: Tones.leafDark,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Tones.leafDark, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('daily_completed'.tr(), style: inkText(18)),
                  Text(
                    'daily_streak_info'.tr(namedArgs: {'count': '$streak'}),
                    style: readText(15),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
