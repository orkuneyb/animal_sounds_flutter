import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../nature/paper.dart';
import '../nature/paw.dart';
import '../nature/tones.dart';
import '../providers/daily_provider.dart';

/// A print for each of the last seven days: orange when the animal of that
/// day was visited, faint when it was not. Today has a ring until then.
class WeekPrints extends StatelessWidget {
  const WeekPrints(this.daily, {super.key, this.evenNone = false});

  final DailyProvider daily;

  /// Whether a streak of 0 days is written, too.
  final bool evenNone;

  static const _days = [
    'day_mon', 'day_tue', 'day_wed', 'day_thu', 'day_fri', 'day_sat', 'day_sun',
  ];

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Row(
            children: [
              for (final day in daily.getStreakCalendar(7))
                Expanded(
                  child: _buildDay(
                    day['date'] as DateTime,
                    visited: day['completed'] as bool,
                    today: day['isToday'] as bool,
                  ),
                ),
            ],
          ),
          if (evenNone || daily.currentStreak > 0) ...[
            const SizedBox(height: 8),
            Text(
              '${daily.currentStreak} ${'streak_days'.tr()}',
              textAlign: TextAlign.center,
              style: inkText(16),
            ),
          ],
        ],
      );

  Widget _buildDay(DateTime date,
          {required bool visited, required bool today}) =>
      Column(
        children: [
          Container(
            width: 38,
            height: 38,
            padding: const EdgeInsets.all(7),
            decoration: today && !visited
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Tones.paw, width: 2.5),
                  )
                : null,
            child: CustomPaint(
              painter: PawPainter(visited ? Tones.paw : const Color(0x4D9A6A36)),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _days[date.weekday - 1].tr(),
              style: inkText(13, color: today ? Tones.bark : KraftPaper.ink),
            ),
          ),
        ],
      );
}
