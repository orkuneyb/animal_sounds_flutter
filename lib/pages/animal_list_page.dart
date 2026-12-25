import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/nature/wooden_header.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/stage/scene.dart';
import 'package:animal_sounds_flutter/utils/search_text.dart';
import 'package:animal_sounds_flutter/widgets/animal_picture.dart';
import 'package:animal_sounds_flutter/widgets/page_banner.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// All animals behind the magnifying glass on the map: a field to write a
/// name in, the groups of 1.7.2 and the animals below them.
class AnimalListPage extends StatefulWidget {
  const AnimalListPage({super.key});

  @override
  State<AnimalListPage> createState() => _AnimalListPageState();
}

class _AnimalListPageState extends State<AnimalListPage> {
  final TextEditingController _field = TextEditingController();
  final ScrollController _scroll = ScrollController();
  AnimalGroup? _group;

  /// The animal on the button of each group.
  static const _guests = {
    AnimalGroup.farm: 'cow',
    AnimalGroup.wild: 'lion',
    AnimalGroup.birds: 'owl',
    AnimalGroup.water: 'dolphin',
    AnimalGroup.small: 'bee',
  };

  @override
  void dispose() {
    _field.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Shows other animals, from the first one on.
  void _show(VoidCallback change) {
    setState(change);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// A name is looked for among all animals, whatever group was open.
  List<Animal> get _shown {
    final query = searchText(_field.text);
    if (query.isEmpty) return AnimalRepository.inGroup(_group);
    return [
      for (final animal in AnimalRepository.animals)
        if (searchText(animal.name.tr()).contains(query)) animal,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context), low = size.height < 480;
    final groups = _buildGroups(low ? 48 : 60);
    return Scaffold(
      // The keyboard covers the end of the list and not the field; the
      // banner must not come to lie right above its keys.
      resizeToAvoidBottomInset: false,
      body: KraftPaper(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    LogButton(
                      size: WoodenHeader.buttonOn(size),
                      icon: Icons.arrow_back_rounded,
                      label: MaterialLocalizations.of(context).backButtonTooltip,
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: _buildField()),
                    if (low) ...[
                      const SizedBox(width: 10),
                      // All of them on a wide screen, else they scroll.
                      Expanded(
                        flex: size.width < 700 ? 1 : 0,
                        child: groups,
                      ),
                    ],
                  ],
                ),
              ),
              const PageBanner(),
              const SizedBox(height: PageBanner.gap),
              if (!low) ...[groups, const SizedBox(height: 8)],
              Expanded(child: _buildAnimals(_shown)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField() => TextField(
        controller: _field,
        onChanged: (_) => _show(() => _group = null),
        textInputAction: TextInputAction.search,
        style: inkText(18),
        cursorColor: Tones.pawDark,
        decoration: InputDecoration(
          hintText: 'search_hint'.tr(),
          hintStyle: inkText(17, color: KraftPaper.ink),
          prefixIcon: const Icon(Icons.search_rounded, color: Tones.bark),
          suffixIcon: _field.text.isEmpty
              ? null
              : IconButton(
                  tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
                  icon: const Icon(Icons.close_rounded, color: Tones.bark),
                  onPressed: () => _show(_field.clear),
                ),
          filled: true,
          fillColor: SheetPainter.color,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
          enabledBorder: _edge(Tones.plank, 2),
          focusedBorder: _edge(Tones.paw, 3),
        ),
      );

  static OutlineInputBorder _edge(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );

  Widget _buildGroups(double side) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            _GroupButton(
              side: side,
              name: 'all'.tr(),
              chosen: _group == null,
              onTap: () => _choose(null),
              child: Icon(Icons.pets_rounded,
                  size: side * .50, color: Tones.pawDark),
            ),
            for (final MapEntry(key: group, value: guest) in _guests.entries)
              _GroupButton(
                side: side,
                name: group.labelKey.tr(),
                chosen: _group == group,
                onTap: () => _choose(group),
                child: AnimalPicture(Animal.pictureOf(guest),
                    shownWidth: side * .72),
              ),
          ],
        ),
      );

  void _choose(AnimalGroup? group) => _show(() {
        _field.clear();
        _group = group;
      });

  Widget _buildAnimals(List<Animal> animals) {
    if (animals.isEmpty) {
      return Align(
        alignment: const Alignment(0, -.6),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('no_results_found'.tr(),
              textAlign: TextAlign.center, style: inkText(19)),
        ),
      );
    }
    final favorites = context.watch<FavoritesProvider>();
    return LayoutBuilder(
      builder: (context, room) {
        final columns = (room.maxWidth / 170).floor().clamp(2, 7);
        final wide = (room.maxWidth - 32 - (columns - 1) * 12) / columns;
        return GridView.builder(
          controller: _scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
              16, 4, 16, 20 + MediaQuery.paddingOf(context).bottom),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            childAspectRatio: .88,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: animals.length,
          itemBuilder: (context, i) => _AnimalTile(
            animal: animals[i],
            wide: wide,
            favorite: favorites.isFavorite(animals[i].index),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => StagePage(animal: animals[i], animals: animals),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GroupButton extends StatelessWidget {
  const _GroupButton({
    required this.side,
    required this.name,
    required this.chosen,
    required this.onTap,
    required this.child,
  });

  final double side;
  final String name;
  final bool chosen;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Semantics(
          selected: chosen,
          child: Pressable(
            semanticLabel: name,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      width: 3, color: chosen ? Tones.paw : Colors.transparent),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: CustomPaint(
                    painter: const LogPainter(),
                    child: SizedBox.square(
                      dimension: side - 6,
                      child: Center(
                        child: SizedBox.square(
                            dimension: side * .72, child: child),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// An animal on the ground of its home, with its name.
class _AnimalTile extends StatelessWidget {
  const _AnimalTile({
    required this.animal,
    required this.wide,
    required this.favorite,
    required this.onTap,
  });

  final Animal animal;
  final double wide;
  final bool favorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        semanticLabel: animal.name.tr(),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: SheetPainter.color,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(color: Tones.shadow, offset: Offset(0, 3)),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Scene.of(animal).look.ground,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: AnimalPicture(animal.imagePath,
                              shownWidth: wide - 22),
                        ),
                      ),
                    ),
                    if (favorite)
                      const PositionedDirectional(
                        top: 6,
                        end: 6,
                        child: Icon(Icons.favorite_rounded,
                            size: 22, color: Tones.berry),
                      ),
                  ],
                ),
              ),
              SizedBox(
                height: 32,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(animal.name.tr(), style: inkText(18)),
                ),
              ),
            ],
          ),
        ),
      );
}
