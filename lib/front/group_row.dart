import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../models/animal_traits.dart';
import '../nature/tones.dart';
import '../nature/touch.dart';
import '../widgets/animal_picture.dart';
import '../widgets/pressable.dart';

/// The groups of animals as round pictures without a word, and two small
/// buttons for parents.
class GroupRow extends StatelessWidget {
  const GroupRow({
    super.key,
    required this.chosen,
    required this.side,
    required this.onChosen,
    required this.last,
    required this.end,
  });

  /// Null stands for all animals.
  final AnimalGroup? chosen;
  final double side;
  final ValueChanged<AnimalGroup?> onChosen;

  /// Scrolls along behind the groups; [end] always stands beside them.
  final Widget last, end;

  /// The animals on the button of each group.
  static const Map<AnimalGroup?, List<String>> _guests = {
    null: ['lion', 'duck', 'frog'],
    AnimalGroup.farm: ['cow'],
    AnimalGroup.wild: ['tiger'],
    AnimalGroup.birds: ['owl'],
    AnimalGroup.water: ['dolphin'],
    AnimalGroup.small: ['bee'],
  };

  @override
  Widget build(BuildContext context) => SizedBox(
        height: side + 2 + Touch.gap,
        child: Row(
          children: [
            Expanded(
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12, 2, 12, Touch.gap),
                itemCount: _guests.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: Touch.gap),
                itemBuilder: (context, i) => i == _guests.length
                    ? last
                    : _buildGroup(_guests.keys.elementAt(i),
                        _guests.values.elementAt(i)),
              ),
            ),
            const SizedBox(width: Touch.gap),
            end,
            const SizedBox(width: 2),
          ],
        ),
      );

  Widget _buildGroup(AnimalGroup? group, List<String> guests) => MergeSemantics(
        child: Semantics(
          selected: group == chosen,
          child: Stirs(
            child: Pressable(
              semanticLabel: (group?.labelKey ?? 'all').tr(),
              onTap: () => onChosen(group),
              child: SizedBox.square(
                dimension: side,
                child: TouchFrame.round(
                  rim: 4,
                  rimColor: group == chosen ? Tones.paw : Colors.white,
                  ground: group?.color ?? const Color(0xFFFFE9B8),
                  child: guests.length == 1
                      ? Padding(
                          padding: EdgeInsets.all(side * .09),
                          child: AnimalPicture(
                              Animal.pictureOf(guests.single),
                              shownWidth: side * .8),
                        )
                      : _buildAll(guests),
                ),
              ),
            ),
          ),
        ),
      );

  /// One above and two below it.
  Widget _buildAll(List<String> guests) => Stack(
        children: [
          for (final (guest, place) in [
            (guests[0], const Alignment(0, -.72)),
            (guests[1], const Alignment(-.62, .62)),
            (guests[2], const Alignment(.62, .62)),
          ])
            Align(
              alignment: place,
              child: SizedBox.square(
                dimension: side * .40,
                child: AnimalPicture(Animal.pictureOf(guest),
                    shownWidth: side * .40),
              ),
            ),
        ],
      );
}
