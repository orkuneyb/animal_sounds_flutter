import 'package:animal_sounds_flutter/nature/fill_bar.dart';
import 'package:animal_sounds_flutter/nature/notice_sheet.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/today/challenge_row.dart';
import 'package:animal_sounds_flutter/widgets/whole_words.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// The challenges of the week, what they ask for and the time that is left.
class WeeklyChallengePage extends StatelessWidget {
  const WeeklyChallengePage({super.key});

  @override
  Widget build(BuildContext context) {
    final week = context.watch<ChallengeProvider>();
    return PaperPage(
      title: 'weekly_challenges_title'.tr(),
      child: PaperScroll(
        children: [
          _buildWeek(week),
          for (final (i, challenge) in week.challenges.indexed) ...[
            const SizedBox(height: 14),
            PaperSheet(
              seed: 11 + i,
              child: ChallengeRow(challenge, explained: true),
            ),
          ],
          if (week.allCompleted) ...[
            const SizedBox(height: 14),
            NoticeSheet(
              icon: Icons.emoji_events_rounded,
              title: 'weekly_challenges_all_completed'.tr(),
              text: 'weekly_challenges_congrats'.tr(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWeek(ChallengeProvider week) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: WholeWords(
                    'weekly_challenges_week'
                        .tr(namedArgs: {'number': '${week.currentWeekNumber}'}),
                    style: inkText(20),
                  ),
                ),
                const SizedBox(width: 12),
                Text(week.weeklyProgress, style: inkText(20)),
              ],
            ),
            Text(
              'weekly_challenges_time_remaining'
                  .tr(namedArgs: {'days': '${week.daysRemaining}'}),
              style: readText(15),
            ),
            const SizedBox(height: 8),
            FillBar(week.totalCount == 0
                ? 0
                : week.completedCount / week.totalCount),
          ],
        ),
      );
}
