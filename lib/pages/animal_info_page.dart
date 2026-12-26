import 'dart:math';

import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/nature/board_button.dart';
import 'package:animal_sounds_flutter/nature/home_look.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/nature/wooden_header.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:animal_sounds_flutter/services/name_reader.dart';
import 'package:animal_sounds_flutter/services/sound_player.dart';
import 'package:animal_sounds_flutter/services/sound_stopper.dart';
import 'package:animal_sounds_flutter/stage/animal_photo.dart';
import 'package:animal_sounds_flutter/widgets/animal_picture.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:animal_sounds_flutter/widgets/whole_words.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Picture facts about one animal for children who cannot read yet: where it
/// lives, what it eats and how big it is, each as one picture and one word
/// that is read aloud on tap. Longer texts sit in a fold-out for grown-ups.
class AnimalInfoPage extends StatefulWidget {
  const AnimalInfoPage({super.key, required this.animal});

  final Animal animal;

  @override
  State<AnimalInfoPage> createState() => _AnimalInfoPageState();
}

class _AnimalInfoPageState extends State<AnimalInfoPage> {
  final NameReader _reader = NameReader();
  final SoundPlayer _call = SoundPlayer();

  /// The text being read aloud right now, or null.
  final ValueNotifier<String?> _speaking = ValueNotifier<String?>(null);
  bool _visitTracked = false;

  Animal get _animal => widget.animal;

  @override
  void initState() {
    super.initState();
    SoundStopper.add(_silence);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_visitTracked) {
      _visitTracked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _trackVisit();
      });
    }
  }

  @override
  void dispose() {
    SoundStopper.remove(_silence);
    _reader.dispose();
    _call.dispose();
    _speaking.dispose();
    super.dispose();
  }

  /// Stops reading when the app is left.
  void _silence() {
    _speaking.value = null;
    _reader.stop();
  }

  /// Reads [text] aloud; a second tap on the same text stops it.
  Future<void> _speak(String text) async {
    final same = _speaking.value == text;
    _silence();
    if (same) return;
    _call.stop();
    _speaking.value = text;
    await _reader.read(text, context.locale.languageCode,
        limit: const Duration(seconds: 25));
    if (mounted && _speaking.value == text) _speaking.value = null;
  }

  /// The photo answers to a finger like the animal everywhere else.
  void _hear() {
    _silence();
    _call.play(_animal.soundPath);
  }

  /// Tracks the visit across discovery, usage stats, badges and challenges.
  void _trackVisit() {
    final discovery = context.read<DiscoveryProvider>();
    final achievements = context.read<AchievementProvider>();

    discovery.markInfoVisited(_animal.index);
    context.read<UsageStatsProvider>().incrementInfoVisited(_animal.index);
    achievements.incrementProgress('first_info', 1);
    achievements.incrementProgress('curious_mind', 1);
    // "Read about every animal" counts distinct animals, not visits.
    achievements.setProgress('animal_expert', discovery.infoVisitedCount);
    achievements.incrementProgress('fact_lover', 1);
    context
        .read<ChallengeProvider>()
        .recordEvent('info', animalId: _animal.index);
  }

  @override
  Widget build(BuildContext context) => PaperPage(
        title: _animal.name.tr(),
        end: _buildHeart(),
        banner: true,
        child: LayoutBuilder(
          builder: (context, room) {
            // The photo stands next to the facts where the screen is low.
            final wide = room.maxWidth > 600 && room.maxWidth > room.maxHeight;
            // It leaves the button below it in view, and upright the first
            // facts, too.
            final photo = _buildPhoto(wide
                ? max(180, (room.maxHeight - 90) * 1.32)
                : max(220, room.maxHeight * .58));
            return PaperScroll(
              width: wide ? 960 : 560,
              children: wide
                  ? [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 2, child: photo),
                          const SizedBox(width: 20),
                          Expanded(flex: 3, child: _buildFacts()),
                        ],
                      ),
                    ]
                  : [photo, const SizedBox(height: 16), _buildFacts()],
            );
          },
        ),
      );

  Widget _buildHeart() => Consumer<FavoritesProvider>(
        builder: (context, favorites, _) {
          final favorite = favorites.isFavorite(_animal.index);
          return LogButton(
            size: WoodenHeader.buttonOn(MediaQuery.sizeOf(context)),
            icon: favorite
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            color: favorite ? Tones.berry : Tones.bark,
            label: 'favorites_title'.tr(),
            onTap: () => favorites.toggleFavorite(_animal.index),
          );
        },
      );

  Widget _buildPhoto(double width) => Column(
        children: [
          Container(
            constraints: BoxConstraints(maxWidth: width),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: _animal.hasSound
                ? Pressable(
                    semanticLabel: 'play_sound'.tr(),
                    onTap: _hear,
                    child: PhotoPrint(_animal),
                  )
                : PhotoPrint(_animal),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: BoardButton(
              label: 'compare'.tr(),
              icon: Icons.compare_arrows_rounded,
              size: 18,
              wood: Wood.plain,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const ComparePage()),
              ),
            ),
          ),
        ],
      );

  Widget _buildFacts() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, sheet) in [
            _FactSheet(
              icon: _animal.home.icon,
              tint: HomeLook.of(_animal.home).ground,
              label: 'info_lives'.tr(),
              value: _animal.home.labelKey.tr(),
              speaking: _speaking,
              onSpeak: _speak,
            ),
            _FactSheet(
              icon: _animal.food.icon,
              tint: const Color(0xFFF3B7A0),
              label: 'info_eats'.tr(),
              value: _animal.food.labelKey.tr(),
              speaking: _speaking,
              onSpeak: _speak,
            ),
            _FactSheet(
              icon: Icons.straighten_rounded,
              tint: const Color(0xFF9BD3E8),
              label: 'info_size'.tr(),
              value: _animal.bigness.labelKey.tr(),
              speaking: _speaking,
              onSpeak: _speak,
              footer: _SizePicture(animal: _animal),
            ),
            for (final fact in _animal.funFacts)
              _FactSheet(
                icon: Icons.lightbulb_rounded,
                tint: const Color(0xFFF6CF6B),
                value: fact.tr(),
                speaking: _speaking,
                onSpeak: _speak,
              ),
            _buildDetails(),
          ].indexed) ...[
            if (i > 0) const SizedBox(height: 14),
            sheet,
          ],
        ],
      );

  /// The long texts, folded away so the page stays picture-first.
  Widget _buildDetails() {
    final rows = <(String, String)>[
      ('description', _animal.description),
      ('size', _animal.size),
      ('weight', _animal.weight),
      ('lifespan', _animal.lifespan),
      ('habitat', _animal.habitat),
      ('diet', _animal.diet),
    ];
    return PaperSheet(
      seed: 9,
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 8),
      // So that the row can show that it is touched.
      child: Material(
        type: MaterialType.transparency,
        child: ExpansionTile(
          shape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 8, 6),
          iconColor: Tones.bark,
          collapsedIconColor: Tones.bark,
          title: Text('info_more'.tr(), style: inkText(18)),
          children: [
            for (final (labelKey, textKey) in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(labelKey.tr(), style: inkText(15)),
                          WholeWords(textKey.tr(), style: readText(15)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _Speaker(
                      text: textKey.tr(),
                      speaking: _speaking,
                      onSpeak: _speak,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One fact on a sheet: a picture, one big word with a small [label] or a
/// sentence without one. A tap reads it aloud.
class _FactSheet extends StatelessWidget {
  const _FactSheet({
    required this.icon,
    required this.tint,
    required this.value,
    required this.speaking,
    required this.onSpeak,
    this.label,
    this.footer,
  });

  final IconData icon;
  final Color tint;
  final String? label;
  final String value;
  final ValueNotifier<String?> speaking;
  final ValueChanged<String> onSpeak;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final spoken = label == null ? value : '$label: $value';
    return Pressable(
      onTap: () => onSpeak(spoken),
      semanticLabel: spoken,
      child: PaperSheet(
        seed: icon.codePoint % 13,
        rim: true,
        padding: const EdgeInsets.fromLTRB(16, 20, 14, 14),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(PaperTile.radius),
                  ),
                  child: Icon(icon, size: 34, color: Tones.bark),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: label == null
                      ? WholeWords(value,
                          style: readText(17, color: Tones.bark))
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label!,
                                style: inkText(15, color: KraftPaper.ink)),
                            WholeWords(value, style: inkText(23)),
                          ],
                        ),
                ),
                const SizedBox(width: 10),
                // Only a sign: the whole sheet is the button.
                _SpeakerSign(text: spoken, speaking: speaking),
              ],
            ),
            ?footer,
          ],
        ),
      ),
    );
  }
}

/// Shows whether [text] is being read.
class _SpeakerSign extends StatelessWidget {
  const _SpeakerSign({required this.text, required this.speaking});

  final String text;
  final ValueNotifier<String?> speaking;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
        valueListenable: speaking,
        builder: (context, current, _) => Icon(
          current == text
              ? Icons.stop_circle_rounded
              : Icons.volume_up_rounded,
          size: 34,
          color: Tones.pawDark,
        ),
      );
}

/// A child next to the animal, drawn to rough scale.
class _SizePicture extends StatelessWidget {
  const _SizePicture({required this.animal});

  final Animal animal;

  @override
  Widget build(BuildContext context) {
    const childHeight = 80.0;
    final side = (childHeight * animal.bigness.scale).clamp(40.0, 136.0);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        height: max(childHeight, side),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Icon(Icons.boy_rounded,
                size: childHeight, color: KraftPaper.pencil),
            const SizedBox(width: 18),
            SizedBox.square(
              dimension: side,
              child: AnimalPicture(animal.imagePath, shownWidth: side),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reads [text] aloud, and stops while it is read.
class _Speaker extends StatelessWidget {
  const _Speaker({
    required this.text,
    required this.speaking,
    required this.onSpeak,
  });

  final String text;
  final ValueNotifier<String?> speaking;
  final ValueChanged<String> onSpeak;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
        valueListenable: speaking,
        builder: (context, current, _) => LogButton(
          size: Touch.least,
          icon: current == text
              ? Icons.stop_circle_rounded
              : Icons.volume_up_rounded,
          color: Tones.pawDark,
          label: 'listen_fact'.tr(),
          onTap: () => onSpeak(text),
        ),
      );
}
