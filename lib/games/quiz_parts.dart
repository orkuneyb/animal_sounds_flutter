import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../models/quiz_question.dart';
import '../nature/fill_bar.dart';
import '../nature/log_button.dart';
import '../nature/paper.dart';
import '../nature/paw.dart';
import '../nature/tones.dart';
import '../nature/touch.dart';
import '../widgets/pressable.dart';
import '../widgets/whole_words.dart';

/// Which question it is, and how much of the quiz is done.
class QuizProgress extends StatelessWidget {
  const QuizProgress({super.key, required this.index, required this.total});

  /// The number of the question, starting at 0.
  final int index;
  final int total;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'quiz_progress.question_progress'.tr(
                      namedArgs: {'current': '${index + 1}', 'total': '$total'}),
                  style: inkText(16),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'quiz_progress.completion'.tr(namedArgs: {
                  'percent': '${(index / total * 100).toInt()}',
                }),
                style: inkText(14, color: KraftPaper.ink),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FillBar((index + 1) / total),
        ],
      );
}

/// The question on a sheet, with the animal or the paw that lets it call.
class QuestionSheet extends StatelessWidget {
  const QuestionSheet({
    super.key,
    required this.question,
    required this.pictureHeight,
    required this.beside,
    required this.onSpeak,
    required this.onPlay,
  });

  final QuizQuestion question;
  final double pictureHeight;

  /// The picture stands next to the words instead of above them.
  final bool beside;
  final VoidCallback onSpeak;
  final ValueChanged<String> onPlay;

  @override
  Widget build(BuildContext context) {
    final picture = _buildPicture();
    final words = WholeWords(
      question.question,
      textAlign: beside ? TextAlign.start : TextAlign.center,
      style: inkText(20).copyWith(height: 1.25),
    );
    final speaker = LogButton(
      size: Touch.least,
      icon: Icons.volume_up_rounded,
      color: Tones.pawDark,
      label: question.question,
      onTap: onSpeak,
    );
    return PaperSheet(
      seed: 5,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
      child: beside && picture != null
          ? Row(
              children: [
                SizedBox.square(dimension: pictureHeight, child: picture),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [words, speaker],
                  ),
                ),
              ],
            )
          : Column(
              children: [
                if (picture != null) ...[
                  SizedBox(height: pictureHeight, child: picture),
                  const SizedBox(height: 10),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(child: words),
                    const SizedBox(width: 8),
                    speaker,
                  ],
                ),
              ],
            ),
    );
  }

  Widget? _buildPicture() {
    final asksSound =
        question.question.contains('quiz_questions.which_animal_sound'.tr());
    if (asksSound) {
      final sound = question.soundPath;
      return sound == null
          ? null
          : Center(child: _SoundPaw(size: min(pictureHeight, 130),
              onTap: () => onPlay(sound)));
    }
    final image = question.imagePath;
    return image == null
        ? null
        : Image.asset(image, fit: BoxFit.contain, excludeFromSemantics: true);
  }
}

/// The paw of a question about a sound. It breathes, so that a child who
/// cannot read finds it.
class _SoundPaw extends StatefulWidget {
  const _SoundPaw({required this.size, required this.onTap});

  final double size;
  final VoidCallback onTap;

  @override
  State<_SoundPaw> createState() => _SoundPawState();
}

class _SoundPawState extends State<_SoundPaw>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  late final Animation<double> _scale = Tween(begin: .92, end: 1.0)
      .animate(CurvedAnimation(parent: _breath, curve: Curves.easeInOut));

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
        scale: _scale,
        child: Pressable(
          semanticLabel: 'play_sound'.tr(),
          onTap: widget.onTap,
          child: PawFace(size: widget.size, icon: Icons.graphic_eq_rounded),
        ),
      );
}

/// How an answer turned out.
enum AnswerMark {
  /// Not known yet, or neither chosen nor right.
  none(SheetPainter.color, Tones.bark, null),
  right(Color(0xFFDDEFCB), Tones.leafDark, Icons.check_circle_rounded),
  wrong(Color(0xFFFBD9D2), Tones.berryDark, Icons.cancel_rounded),

  /// Taken away by a hint.
  gone(KraftPaper.faint, KraftPaper.pencil, Icons.close_rounded);

  const AnswerMark(this.ground, this.ink, this.sign);

  final Color ground, ink;
  final IconData? sign;

  /// The line around it: the other two have none.
  Color? get edge => this == right || this == wrong ? ink : null;
}

/// One answer of the quiz, with a button that reads it aloud.
class AnswerTile extends StatelessWidget {
  const AnswerTile({
    super.key,
    required this.letter,
    required this.text,
    required this.mark,
    required this.onTap,
    required this.onSpeak,
  });

  final String letter;
  final String text;
  final AnswerMark mark;
  final VoidCallback? onTap;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Pressable(
              semanticLabel: '$letter, $text',
              onTap: onTap,
              child: PaperTile(
                color: mark.ground,
                edge: mark.edge,
                raised: onTap != null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: _least - 10),
                  child: Row(
                    children: [
                      const SizedBox(width: 6),
                      _buildSign(),
                      const SizedBox(width: 12),
                      Expanded(
                        child: WholeWords(
                          text,
                          style: inkText(18, color: mark.ink).copyWith(
                            decoration: mark == AnswerMark.gone
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: mark.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: Touch.gap),
          // It lies next to the answer and not on it: two things to tap.
          mark == AnswerMark.gone
              ? const SizedBox(width: _least)
              : LogButton(
                  size: _least,
                  icon: Icons.volume_up_rounded,
                  color: Tones.pawDark,
                  label: text,
                  onTap: onSpeak,
                ),
        ],
      );

  static const double _least = Touch.least;

  /// The letter, and in its place how it turned out: the words stay where
  /// they are.
  Widget _buildSign() => SizedBox.square(
        dimension: 36,
        child: mark.sign == null
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: Tones.heartwood,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(child: Text(letter, style: inkText(17))),
              )
            : Icon(mark.sign, size: 36, color: mark.ink),
      );
}
