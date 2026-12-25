import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/weekly_challenge.dart';
import '../nature/paper.dart';
import '../nature/tones.dart';
import '../providers/challenge_provider.dart';
import '../utils/icon_helper.dart';
import '../widgets/pressable.dart';

/// The challenges of this week on a sheet nailed into the notebook.
class WeekSheet extends StatelessWidget {
  const WeekSheet({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final week = context.watch<ChallengeProvider>();
    return Pressable(
      semanticLabel: '${'weekly_challenges'.tr()} ${week.weeklyProgress}',
      onTap: onTap,
      child: PaperSheet(
        seed: 5,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const SizedBox(width: 8),
                Expanded(
                  child: Text('weekly_challenges'.tr(), style: inkText(20)),
                ),
                const SizedBox(width: 8),
                Text(week.weeklyProgress, style: inkText(20)),
                const SizedBox(width: 8),
              ],
            ),
            for (final challenge in week.challenges) ...[
              const SizedBox(height: 14),
              _ChallengeRow(challenge),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChallengeRow extends StatelessWidget {
  const _ChallengeRow(this.challenge);

  final WeeklyChallenge challenge;

  @override
  Widget build(BuildContext context) {
    final done = challenge.isCompleted;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? Tones.leafDark : KraftPaper.color,
          ),
          child: Icon(
            done
                ? Icons.check_rounded
                : challengeIconFromCodePoint(challenge.iconCodePoint),
            size: 24,
            color: done ? Colors.white : Tones.bark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(challenge.titleKey.tr(), style: inkText(16)),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: challenge.progressPercent,
                  minHeight: 8,
                  color: Tones.leafDark,
                  backgroundColor: const Color(0xFFE5D3AC),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '${challenge.progress.clamp(0, challenge.target)}/${challenge.target}',
          style: inkText(15, color: KraftPaper.ink),
        ),
      ],
    );
  }
}
