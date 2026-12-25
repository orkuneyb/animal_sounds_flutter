import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../models/animal.dart';
import '../models/animal_traits.dart';
import '../nature/home_look.dart';
import '../repositories/animal_repository.dart';
import '../stage/stage_facts.dart';
import '../widgets/animal_picture.dart';

/// The index of the album: a tab for every home, cut in the colour of its
/// ground, with one of its animals on it. Where there is no room for all of
/// them it follows the page that is open.
class IndexTabs extends StatefulWidget {
  const IndexTabs({
    super.key,
    required this.homes,
    required this.current,
    required this.onChosen,
  });

  final List<AnimalHome> homes;

  /// The place of the open page in [homes].
  final int current;
  final ValueChanged<int> onChosen;

  /// The least height of a tab.
  static const double least = 48;

  @override
  State<IndexTabs> createState() => _IndexTabsState();
}

class _IndexTabsState extends State<IndexTabs> {
  ScrollController? _scroll;
  double _tall = 0, _room = 0;

  @override
  void didUpdateWidget(IndexTabs old) {
    super.didUpdateWidget(old);
    if (old.current != widget.current) _showCurrent();
  }

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  /// Where the list has to stand so that the current tab is in its middle.
  double get _place => (_tall * (widget.current + .5) - _room / 2)
      .clamp(0.0, max(0.0, _tall * widget.homes.length - _room));

  void _showCurrent() {
    if (_scroll?.hasClients ?? false) {
      _scroll!.animateTo(_place,
          duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, room) {
          _room = room.maxHeight;
          _tall = max(IndexTabs.least, _room / widget.homes.length);
          return ListView.builder(
            controller: _scroll ??=
                ScrollController(initialScrollOffset: _place),
            padding: EdgeInsets.zero,
            itemExtent: _tall,
            itemCount: widget.homes.length,
            itemBuilder: (context, i) => _buildTab(i, room.maxWidth),
          );
        },
      );

  Widget _buildTab(int i, double wide) {
    final home = widget.homes[i], look = HomeLook.of(home);
    final current = i == widget.current;
    final guest = AnimalRepository.animals
        .firstWhere((animal) => animal.name == look.guests.first);
    return Semantics(
      button: true,
      selected: current,
      label: home.labelKey.tr(),
      excludeSemantics: true,
      onTap: () => widget.onChosen(i),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onChosen(i),
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(vertical: 2),
            width: current ? wide : wide * .80,
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(
              color: look.ground,
              borderRadius: BorderRadiusDirectional.horizontal(
                  start: Radius.circular(wide * .30)),
              border: current ? Border.all(color: Colors.white, width: 2.5) : null,
            ),
            child: _Guest(guest),
          ),
        ),
      ),
    );
  }
}

/// The animal of a tab, standing on its lower edge.
class _Guest extends StatelessWidget {
  const _Guest(this.animal);

  final Animal animal;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, room) {
          final box = boxOf(animal), size = room.biggest;
          final side = min(size.height * .90 / box.height,
              size.width * .92 / box.width);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: size.width / 2 - side * box.middle,
                top: size.height * .95 - side * box.bottom,
                width: side,
                height: side,
                child: AnimalPicture(animal.imagePath, shownWidth: side),
              ),
            ],
          );
        },
      );
}
