import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/animal.dart';
import '../nature/paper.dart';
import '../nature/paw.dart';
import '../nature/tones.dart';
import '../providers/daily_provider.dart';
import '../stage/scene.dart';
import '../stage/stage_facts.dart';
import '../widgets/animal_picture.dart';
import '../widgets/pressable.dart';

/// The animal of the day as a photo in the notebook, and below it the last
/// seven days as paw prints.
class DayPhoto extends StatelessWidget {
  const DayPhoto({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final daily = context.watch<DailyProvider>();
    final animal = daily.getDailyAnimal();
    final name = animal.name.tr();
    return Pressable(
      semanticLabel: '${'animal_of_the_day'.tr()}: $name',
      onTap: onTap,
      child: Column(
        children: [
          Transform.rotate(
            angle: -.022,
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Tones.shadow, offset: Offset(1, 4)),
                ],
              ),
              child: Column(
                children: [
                  AspectRatio(aspectRatio: 1.32, child: _Photo(animal)),
                  const SizedBox(height: 6),
                  Text(
                    'animal_of_the_day'.tr(),
                    textAlign: TextAlign.center,
                    style: inkText(14, color: KraftPaper.ink),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(name, style: inkText(28)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          _WeekPrints(daily),
        ],
      ),
    );
  }
}

/// The animal in the landscape it lives in.
class _Photo extends StatelessWidget {
  const _Photo(this.animal);

  final Animal animal;

  /// Where its lower end is, as a share of the height of the photo, for an
  /// animal that takes [tall] of it. What an animal holds on to ends at the
  /// edge of the photo, not in the air.
  double _ground(double tall) => switch (moveOf(animal)) {
        StageMove.stands => .92,
        StageMove.perches => 1.03,
        StageMove.hangs => tall - .02,
        StageMove.drifts => .88,
        StageMove.floats => .5 + tall / 2,
      };

  @override
  Widget build(BuildContext context) {
    final scene = Scene.of(animal), box = boxOf(animal);
    return ColoredBox(
      color: scene.look.haze,
      child: LayoutBuilder(
        builder: (context, room) {
          final size = room.biggest;
          final tall = min(size.height * .76,
              size.width * .84 / box.width * box.height);
          final side = tall / box.height;
          final foot = Offset(
              size.width / 2, size.height * _ground(tall / size.height));
          return ClipRect(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    scene.picture,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, .5),
                    // The file is as large as a tablet.
                    cacheHeight:
                        (size.height * MediaQuery.devicePixelRatioOf(context))
                            .ceil(),
                    errorBuilder: (_, _, _) => const SizedBox(),
                  ),
                ),
                if (moveOf(animal) == StageMove.stands)
                  Positioned(
                    left: foot.dx - side * box.width / 2,
                    top: foot.dy - tall * .05,
                    width: side * box.width,
                    height: tall * .10,
                    child: const DecoratedBox(
                      decoration: ShapeDecoration(
                          color: Tones.shadow, shape: OvalBorder()),
                    ),
                  ),
                Positioned(
                  left: foot.dx - side * box.middle,
                  top: foot.dy - side * box.bottom,
                  width: side,
                  height: side,
                  child: AnimalPicture(animal.imagePath, shownWidth: side),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A print for each of the last seven days: orange when the animal of that
/// day was visited, faint when it was not. Today has a ring until then.
class _WeekPrints extends StatelessWidget {
  const _WeekPrints(this.daily);

  final DailyProvider daily;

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
          if (daily.currentStreak > 0) ...[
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
