import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../nature/board_button.dart';
import '../nature/paper.dart';
import '../nature/plank.dart';
import '../nature/tones.dart';
import '../utils/system_bars.dart';
import '../widgets/after_rest.dart';
import '../widgets/rewarded_ad_button.dart';
import '../widgets/whole_words.dart';
import 'score_parts.dart';

/// The share of right answers from which a quiz gets stars and praise.
const double greatRate = .7;

/// Slides the results of a quiz in on a sheet of paper. It only goes with one
/// of its buttons or the back button of the system, which counts as
/// [onFinish]: the child would otherwise be left on a quiz that is over, with
/// the score lost.
Future<void> showQuizResults(
  BuildContext context, {
  required int score,
  required int total,
  required ValueChanged<BuildContext> onFinish,
  required ValueChanged<BuildContext> onAgain,
  required VoidCallback onAdStarted,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      builder: (sheet) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) onFinish(sheet);
        },
        child: SystemBars(
          // It comes by itself, over the answers.
          child: AfterRest(
            child: _Results(
              score: score,
              total: total,
              onFinish: () => onFinish(sheet),
              onAgain: () => onAgain(sheet),
              onAdStarted: onAdStarted,
            ),
          ),
        ),
      ),
    );

class _Results extends StatefulWidget {
  const _Results({
    required this.score,
    required this.total,
    required this.onFinish,
    required this.onAgain,
    required this.onAdStarted,
  });

  final int score, total;
  final VoidCallback onFinish, onAgain, onAdStarted;

  @override
  State<_Results> createState() => _ResultsState();
}

class _ResultsState extends State<_Results> {
  /// Only the number shown is doubled, never the score that is saved.
  bool _doubled = false;

  /// Rate and stars always follow the real score, also after doubling.
  double get _rate => widget.score / widget.total;
  bool get _great => _rate >= greatRate;
  String get _rateText => 'quiz_result.success_rate'
      .tr(namedArgs: {'percent': (_rate * 100).toStringAsFixed(0)});

  @override
  Widget build(BuildContext context) {
    // Lying down, the ring stands next to the words.
    final low = MediaQuery.sizeOf(context).height < 480;
    final words = [
      WholeWords(
        'quiz_result.completed'.tr(),
        textAlign: TextAlign.center,
        style: inkText(25),
      ),
      if (_great) ...[
        const SizedBox(height: 8),
        Stars((_rate * 3).ceil(), size: low ? 32 : 40),
      ],
      const SizedBox(height: 8),
      Text(_rateText, textAlign: TextAlign.center, style: readText(17)),
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 26, 20, 24 + MediaQuery.paddingOf(context).bottom),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              if (low)
                Row(
                  children: [
                    _buildRing(),
                    const SizedBox(width: 16),
                    Expanded(child: Column(children: words)),
                  ],
                )
              else ...[
                words.first,
                const SizedBox(height: 18),
                _buildRing(),
                const SizedBox(height: 6),
                ...words.skip(1),
              ],
              const SizedBox(height: 16),
              _doubled ? _buildDoubled() : _buildDoubling(),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: BoardButton(
                      label: 'finish'.tr(),
                      size: 18,
                      wood: Wood.plain,
                      onTap: widget.onFinish,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: BoardButton(
                      label: 'play_again'.tr(),
                      icon: Icons.replay_rounded,
                      size: 18,
                      seed: 9,
                      onTap: widget.onAgain,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// How much of the quiz was right.
  Widget _buildRing() => SizedBox.square(
        dimension: 124,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: const EdgeInsets.all(6),
              child: CircularProgressIndicator(
                value: _rate,
                strokeWidth: 12,
                color: _great ? Tones.leafDark : Tones.pawDark,
                strokeCap: StrokeCap.round,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _doubled
                          ? '${widget.score * 2}'
                          : '${widget.score}/${widget.total}',
                      style: inkText(30).copyWith(height: 1.05),
                    ),
                    Text(
                      // "%40" or "40%", as the line below has it.
                      _rateText.split(':').last.trim(),
                      style: inkText(15, color: KraftPaper.ink),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildDoubling() => RewardedAdButton(
        rewardDescription: 'watch_ad_double_score'.tr(),
        placement: 'quiz_double_score',
        onAdStarted: widget.onAdStarted,
        onRewardEarned: (_) {
          if (mounted) setState(() => _doubled = true);
        },
      );

  Widget _buildDoubled() => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle_rounded,
              color: Tones.leafDark, size: 26),
          const SizedBox(width: 8),
          Flexible(
            child: Text('score_doubled'.tr(),
                style: inkText(17, color: Tones.leafDark)),
          ),
        ],
      );
}
