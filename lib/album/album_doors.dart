import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../nature/paper.dart';
import '../nature/tones.dart';
import '../widgets/pressable.dart';

/// What else is kept in the album: the favourites, the paintings and the
/// badges. Paper tags with a word each, or only their signs where the screen
/// is low.
class AlbumDoors extends StatelessWidget {
  const AlbumDoors({
    super.key,
    required this.onFavorites,
    required this.onPaintings,
    required this.onBadges,
    this.upright = false,
  });

  final VoidCallback onFavorites, onPaintings, onBadges;

  /// One below the other, without words.
  final bool upright;

  @override
  Widget build(BuildContext context) {
    final tags = [
      _Tag(Icons.favorite_rounded, Tones.berry, 'favorites_title'.tr(),
          onFavorites, words: !upright),
      _Tag(Icons.palette_rounded, Tones.leafDark, 'gallery_title'.tr(),
          onPaintings, words: !upright),
      _Tag(Icons.emoji_events_rounded, Tones.pawDark, 'achievements_title'.tr(),
          onBadges, words: !upright),
    ];
    if (upright) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: tags,
      );
    }
    return Row(
      children: [
        for (final (i, tag) in tags.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: tag),
        ],
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.icon, this.color, this.word, this.onTap,
      {required this.words});

  final IconData icon;
  final Color color;
  final String word;
  final VoidCallback onTap;
  final bool words;

  @override
  Widget build(BuildContext context) => Pressable(
        semanticLabel: word,
        onTap: onTap,
        child: Container(
          width: words ? null : 48,
          height: words ? 54 : 48,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: SheetPainter.color,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(color: Tones.shadow, offset: Offset(0, 3)),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 26, color: color),
              if (words)
                SizedBox(
                  height: 18,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(word, style: inkText(13)),
                  ),
                ),
            ],
          ),
        ),
      );
}
