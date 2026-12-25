import 'dart:math';

import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/question.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/nature/wooden_header.dart';
import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/stage/scene.dart';
import 'package:animal_sounds_flutter/transitions/page_transitions.dart';
import 'package:animal_sounds_flutter/widgets/animal_picture.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// The animals with a heart. They go with a tap on it or pushed to the side.
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  Future<void> _clear(BuildContext context) async {
    final favorites = context.read<FavoritesProvider>();
    final sure = await askOnPaper(
      context,
      title: 'clear_favorites_title'.tr(),
      text: 'clear_favorites_message'.tr(),
      no: 'cancel'.tr(),
      yes: 'clear'.tr(),
      danger: true,
    );
    if (sure) favorites.clearFavorites();
  }

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider>();
    final animals = favorites.favoriteAnimals;
    return PaperPage(
      title: 'favorites'.tr(),
      banner: true,
      end: favorites.favorites.isEmpty
          ? null
          : LogButton(
              size: WoodenHeader.buttonOn(MediaQuery.sizeOf(context)),
              icon: Icons.delete_outline_rounded,
              label: 'clear_favorites_title'.tr(),
              onTap: () => _clear(context),
            ),
      child: favorites.favorites.isEmpty
          ? const _Empty()
          : LayoutBuilder(
              builder: (context, room) => ListView.builder(
                padding: EdgeInsets.fromLTRB(
                    max(16, (room.maxWidth - 620) / 2),
                    8,
                    max(16, (room.maxWidth - 620) / 2),
                    12),
                itemCount: animals.length,
                itemBuilder: (context, i) => _FavoriteTile(
                  key: ValueKey(animals[i].index),
                  animal: animals[i],
                  onRemove: () => favorites.toggleFavorite(animals[i].index),
                  onTap: () => Navigator.push(
                    context,
                    PageTransitions.createScaleTransition(
                        AnimalInfoPage(animal: animals[i])),
                  ),
                ),
              ),
            ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: PaperSheet(
              seed: 7,
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Column(
                children: [
                  const Icon(Icons.favorite_border_rounded,
                      size: 72, color: Tones.berry),
                  const SizedBox(height: 14),
                  Text('no_favorites_yet'.tr(),
                      textAlign: TextAlign.center, style: inkText(19)),
                ],
              ),
            ),
          ),
        ),
      );
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({
    super.key,
    required this.animal,
    required this.onRemove,
    required this.onTap,
  });

  final Animal animal;
  final VoidCallback onRemove;
  final VoidCallback onTap;

  static const double _picture = 76;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Dismissible(
          key: ValueKey('dismiss_${animal.index}'),
          direction: DismissDirection.endToStart,
          onDismissed: (_) => onRemove(),
          background: Container(
            decoration: BoxDecoration(
              color: Tones.berryDark,
              borderRadius: BorderRadius.circular(PaperTile.radius),
            ),
            alignment: AlignmentDirectional.centerEnd,
            padding: const EdgeInsetsDirectional.only(end: 24),
            child: const Icon(Icons.delete_outline_rounded,
                color: Tones.carved, size: 30),
          ),
          // The heart lies next to what opens the animal and not on it, so
          // that a screen reader finds both.
          child: PaperTile(
            child: Row(
              children: [
                Expanded(
                  child: Pressable(
                    semanticLabel: animal.name.tr(),
                    onTap: onTap,
                    child: _buildAnimal(),
                  ),
                ),
                const SizedBox(width: 8),
                LogButton(
                  size: 48,
                  icon: Icons.favorite_rounded,
                  color: Tones.berry,
                  label: 'favorites_title'.tr(),
                  onTap: onRemove,
                ),
                const SizedBox(width: 6),
              ],
            ),
          ),
        ),
      );

  Widget _buildAnimal() => Row(
        children: [
          Container(
            width: _picture,
            height: _picture,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Scene.of(animal).look.ground,
              borderRadius: BorderRadius.circular(PaperTile.radius - 4),
            ),
            child: AnimalPicture(animal.imagePath, shownWidth: _picture - 10),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(animal.name.tr(), style: inkText(19)),
                Text(
                  animal.description.tr(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: readText(14),
                ),
              ],
            ),
          ),
        ],
      );
}
