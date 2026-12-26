import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../nature/paper.dart';
import '../providers/challenge_provider.dart';
import '../widgets/pressable.dart';
import '../widgets/whole_words.dart';
import 'challenge_row.dart';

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
        rim: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const SizedBox(width: 8),
                Expanded(
                  child:
                      WholeWords('weekly_challenges'.tr(), style: inkText(20)),
                ),
                const SizedBox(width: 8),
                Text(week.weeklyProgress, style: inkText(20)),
                const SizedBox(width: 8),
              ],
            ),
            for (final challenge in week.challenges) ...[
              const SizedBox(height: 14),
              ChallengeRow(challenge),
            ],
          ],
        ),
      ),
    );
  }
}
