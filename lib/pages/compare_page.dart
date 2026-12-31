import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

import '../front/filled_animal.dart';
import '../games/animal_chooser.dart';
import '../models/animal.dart';
import '../nature/board_button.dart';
import '../nature/log_button.dart';
import '../nature/paper.dart';
import '../nature/paper_page.dart';
import '../nature/tones.dart';
import '../nature/touch.dart';
import '../nature/wooden_header.dart';
import '../repositories/animal_repository.dart';
import '../services/name_reader.dart';
import '../services/sound_player.dart';
import '../stage/animal_photo.dart';
import '../utils/animal_data_parser.dart';
import '../utils/local_numbers.dart';
import '../widgets/comparison_bar_widget.dart';
import '../widgets/fitted_name.dart';
import '../widgets/pressable.dart';
import '../widgets/whole_words.dart';

/// Two animals next to each other: who is bigger, heavier, lives longer, and
/// where they live and what they eat.
class ComparePage extends StatefulWidget {
  const ComparePage({super.key});

  @override
  State<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends State<ComparePage> {
  Animal? _left;
  Animal? _right;
  final SoundPlayer _sound = SoundPlayer();
  bool _isPlayingBoth = false;

  // Force a rebuild of comparison bars to re-trigger animations.
  Key _comparisonKey = UniqueKey();

  final NameReader _reader = NameReader();

  @override
  void initState() {
    super.initState();
    // Says by itself what can be done here.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _reader.read('game_compare_desc'.tr(),
            Localizations.localeOf(context).languageCode);
      }
    });
  }

  @override
  void dispose() {
    _reader.dispose();
    _sound.dispose();
    super.dispose();
  }

  Future<void> _selectAnimal(bool isLeft) async {
    _reader.stop();
    final animal = await chooseAnimal(context);
    if (animal == null || !mounted) return;
    _sound.stop();
    setState(() {
      if (isLeft) {
        _left = animal;
      } else {
        _right = animal;
      }
      _comparisonKey = UniqueKey();
    });
  }

  void _swap() {
    _sound.stop();
    setState(() {
      final temp = _left;
      _left = _right;
      _right = temp;
      _comparisonKey = UniqueKey();
    });
  }

  Future<void> _playBothSounds() async {
    if (_left == null || _right == null || _isPlayingBoth) return;
    setState(() => _isPlayingBoth = true);

    // An animal whose sound is not added yet is skipped. Leaving the page,
    // leaving the app or choosing another animal ends the playing.
    for (final animal in [_left!, _right!]) {
      if (!animal.hasSound) continue;
      if (!await _sound.playToEnd(animal.soundPath)) break;
    }

    if (mounted) setState(() => _isPlayingBoth = false);
  }

  @override
  Widget build(BuildContext context) {
    final left = _left, right = _right;
    return PaperPage(
      title: 'compare_title'.tr(),
      end: left == null || right == null
          ? null
          : LogButton(
              size: WoodenHeader.buttonOn(MediaQuery.sizeOf(context)),
              icon: Icons.swap_horiz_rounded,
              label: 'compare_swap'.tr(),
              onTap: _swap,
            ),
      child: LayoutBuilder(
        builder: (context, room) {
          if (left == null || right == null) {
            return _buildChoosing(room.biggest);
          }
          // The photos stand next to the bars where the screen is low.
          final wide = room.maxWidth > 600 && room.maxWidth > room.maxHeight;
          final animals = _buildAnimals();
          final facts = _Comparison(left, right, key: _comparisonKey);
          return PaperScroll(
            width: wide ? 1000 : 620,
            children: wide
                ? [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: animals),
                        const SizedBox(width: 20),
                        Expanded(child: facts),
                      ],
                    ),
                  ]
                : [
                    animals,
                    const SizedBox(height: 18),
                    facts,
                  ],
          );
        },
      ),
    );
  }

  /// Until both animals are there the two places for them fill the page: there
  /// is nothing else to do.
  Widget _buildChoosing(Size room) {
    final beside = room.width > room.height || room.height < 420;
    final places = [
      for (final left in const [true, false])
        Expanded(
          child: Padding(
            // They stand a little crooked.
            padding: const EdgeInsets.all(5),
            child: _Place(
              animal: left ? _left : _right,
              guest: left ? 'elephant' : 'mouse',
              color: left
                  ? ComparisonBarWidget.first
                  : ComparisonBarWidget.second,
              fills: true,
              onTap: () => _selectAnimal(left),
            ),
          ),
        ),
    ];
    return Center(
      child: ConstrainedBox(
        constraints: beside
            ? const BoxConstraints(maxWidth: 1080, maxHeight: 560)
            : const BoxConstraints(maxWidth: 620),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Flex(
            direction: beside ? Axis.horizontal : Axis.vertical,
            children: [places.first, const _Versus(), places.last],
          ),
        ),
      ),
    );
  }

  /// The two photos and, once both are there, the button for their sounds.
  Widget _buildAnimals() {
    final left = _left, right = _right;
    final calls = left != null &&
        right != null &&
        (left.hasSound || right.hasSound);
    return Column(
      children: [
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _Place(
                animal: left,
                color: ComparisonBarWidget.first,
                onTap: () => _selectAnimal(true),
              ),
            ),
            const SizedBox(width: 8),
            const _Versus(),
            const SizedBox(width: 8),
            Expanded(
              child: _Place(
                animal: right,
                color: ComparisonBarWidget.second,
                onTap: () => _selectAnimal(false),
              ),
            ),
          ],
        ),
        if (calls) ...[
          const SizedBox(height: 18),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: BoardButton(
              label: (_isPlayingBoth ? 'compare_playing' : 'compare_play_both')
                  .tr(),
              icon: _isPlayingBoth
                  ? Icons.volume_up_rounded
                  : Icons.play_arrow_rounded,
              size: 19,
              onTap: _isPlayingBoth ? null : _playBothSounds,
            ),
          ),
        ],
      ],
    );
  }
}

/// Where an animal is put: its photo, or an empty one with a plus. The strip
/// below the name has the colour of its bars.
class _Place extends StatelessWidget {
  const _Place({
    required this.animal,
    required this.color,
    required this.onTap,
    this.guest,
    this.fills = false,
  });

  final Animal? animal;

  /// The name of the one that waits here, pale, until another is chosen.
  final String? guest;

  /// Takes all the height it is given.
  final bool fills;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final animal = this.animal;
    final name = (animal?.name ?? 'compare_select').tr();
    final below = [
      SizedBox(
        height: 30,
        width: double.infinity,
        child: FittedName(name, style: inkText(18)),
      ),
      const SizedBox(height: 4),
      Container(
        height: 7,
        width: 56,
        decoration: BoxDecoration(
          color: animal == null ? KraftPaper.faint : color,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    ];
    return Stirs(
      child: Pressable(
        semanticLabel: name,
        onTap: onTap,
        child: animal == null
            ? PhotoPrint.blank(_buildEmpty(), below: below, fills: fills)
            : PhotoPrint(animal, below: below, fills: fills),
      ),
    );
  }

  Widget _buildEmpty() => ColoredBox(
        color: const Color(0xFFF1E0BC),
        child: Stack(
          children: [
            if (guest case final name?)
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: FilledAnimal(
                    AnimalRepository.animals
                        .firstWhere((animal) => animal.name == name),
                    pale: true,
                  ),
                ),
              ),
            const Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  // Beside the animal and not on it.
                  alignment: AlignmentDirectional.bottomEnd,
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: Tones.paw,
                    foregroundColor: Colors.white,
                    child: Icon(Icons.add_rounded, size: 50),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

/// One against the other.
class _Versus extends StatelessWidget {
  const _Versus();

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: const LogPainter(),
        child: SizedBox.square(
          dimension: 44,
          child: Center(
            child: Text('VS',
                textScaler: TextScaler.noScaling, style: inkText(16)),
          ),
        ),
      );
}

class _Comparison extends StatelessWidget {
  const _Comparison(this.left, this.right, {super.key});

  final Animal left, right;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final (i, (word, icon, content)) in [
            (
              'size',
              Icons.straighten_rounded,
              _buildBars(
                AnimalDataParser.parseSize(left.size.tr()),
                AnimalDataParser.parseSize(right.size.tr()),
                (value) => _shortNumericLabel(
                    value, 'cm', context.locale.toString()),
              ),
            ),
            (
              'weight',
              Icons.fitness_center_rounded,
              _buildBars(
                AnimalDataParser.parseWeight(left.weight.tr()),
                AnimalDataParser.parseWeight(right.weight.tr()),
                (value) => weightLabel(value, context.locale.toString()),
              ),
            ),
            (
              'lifespan',
              Icons.hourglass_bottom_rounded,
              _buildBars(
                AnimalDataParser.parseLifespan(left.lifespan.tr()),
                AnimalDataParser.parseLifespan(right.lifespan.tr()),
                (value) => _shortNumericLabel(value, 'compare_years'.tr(),
                    context.locale.toString()),
              ),
            ),
            (
              'habitat',
              Icons.forest_rounded,
              _buildTexts(left.habitat.tr(), right.habitat.tr()),
            ),
            (
              'diet',
              Icons.restaurant_rounded,
              _buildTexts(left.diet.tr(), right.diet.tr()),
            ),
          ].indexed) ...[
            if (i > 0) const SizedBox(height: 14),
            PaperSheet(
              seed: i + 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 24, color: Tones.bark),
                      const SizedBox(width: 8),
                      Expanded(
                          child: WholeWords(word.tr(), style: inkText(17))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  content,
                ],
              ),
            ),
          ],
        ],
      );

  /// The shortest bar drawn, as a part of the longest one. An ant next to an
  /// elephant would otherwise have no bar at all.
  static const double _shortestBar = 0.06;

  Widget _buildBars(
    double left,
    double right,
    String Function(double value) label,
  ) {
    // An unknown value (0) keeps an empty bar.
    double drawn(double value) => value == 0
        ? 0
        : math.max(value, math.max(left, right) * _shortestBar);

    return ComparisonBarWidget(
      leftLabel: label(left),
      rightLabel: label(right),
      leftValue: drawn(left),
      rightValue: drawn(right),
    );
  }

  Widget _buildTexts(String left, String right) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, (text, color)) in [
            (left, ComparisonBarWidget.first),
            (right, ComparisonBarWidget.second),
          ].indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Color.lerp(SheetPainter.color, color, .16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: WholeWords(text,
                    style: readText(15, color: Tones.bark)),
              ),
            ),
          ],
        ],
      );
}

/// A weight with the unit that suits it: "5.5 t", "3.5 kg", "21 g", "3 mg".
@visibleForTesting
String weightLabel(double kilograms, String locale) {
  final grams = kilograms * 1000;
  if (kilograms >= 1000) {
    return _shortNumericLabel(kilograms / 1000, 't', locale);
  }
  if (grams >= 1000) return _shortNumericLabel(kilograms, 'kg', locale);
  if (grams >= 1) return _shortNumericLabel(grams, 'g', locale);
  return _shortNumericLabel(grams * 1000, 'mg', locale);
}

String _shortNumericLabel(double value, String unit, String locale) =>
    value == 0 ? '-' : '${localNumber(value, locale)} $unit';
