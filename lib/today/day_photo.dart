import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../nature/paper.dart';
import '../providers/daily_provider.dart';
import '../stage/animal_photo.dart';
import '../widgets/pressable.dart';
import 'week_prints.dart';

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
          PhotoPrint(
            animal,
            below: [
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
          const SizedBox(height: 18),
          WeekPrints(daily),
        ],
      ),
    );
  }
}
