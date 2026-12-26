import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../models/weekly_challenge.dart';
import '../nature/fill_bar.dart';
import '../nature/paper.dart';
import '../nature/tones.dart';
import '../utils/icon_helper.dart';
import '../widgets/whole_words.dart';

/// One challenge of the week and how far it is; [explained] also tells what
/// there is to do.
class ChallengeRow extends StatelessWidget {
  const ChallengeRow(this.challenge, {super.key, this.explained = false});

  final WeeklyChallenge challenge;
  final bool explained;

  @override
  Widget build(BuildContext context) {
    final done = challenge.isCompleted;
    final sign = explained ? 48.0 : 40.0;
    return Row(
      children: [
        Container(
          width: sign,
          height: sign,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? Tones.leafDark : KraftPaper.color,
          ),
          child: Icon(
            done
                ? Icons.check_rounded
                : challengeIconFromCodePoint(challenge.iconCodePoint),
            size: sign * .6,
            color: done ? Colors.white : Tones.bark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WholeWords(challenge.titleKey.tr(),
                  style: inkText(explained ? 18 : 16)),
              if (explained)
                WholeWords(challenge.descriptionKey.tr(),
                    style: readText(15)),
              const SizedBox(height: 5),
              FillBar(challenge.progressPercent, height: 8),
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
