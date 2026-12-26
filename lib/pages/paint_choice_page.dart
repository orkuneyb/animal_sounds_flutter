import 'package:animal_sounds_flutter/front/filled_animal.dart';
import 'package:animal_sounds_flutter/front/front_banner.dart';
import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/paint/reveal_painter.dart';
import 'package:animal_sounds_flutter/pages/paint_page.dart';
import 'package:animal_sounds_flutter/providers/coloring_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/stage/scene.dart';
import 'package:animal_sounds_flutter/utils/open_page.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// All animals to paint: those that have a painting in their colours, the
/// others pale. The page fills with colour as a child paints.
class PaintChoicePage extends StatefulWidget {
  const PaintChoicePage({super.key});

  @override
  State<PaintChoicePage> createState() => _PaintChoicePageState();
}

class _PaintChoicePageState extends State<PaintChoicePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final gallery = context.read<ColoringProvider>();
      if (!gallery.isLoaded) gallery.loadSavedPaintings();
    });
  }

  @override
  Widget build(BuildContext context) {
    final painted = context.watch<ColoringProvider>().paintedAnimals;
    final animals = AnimalRepository.familiarFirst;
    return Scaffold(
      body: KraftPaper(
        child: SafeArea(
          bottom: false,
          child: Stirring(
            child: Column(
              children: [
                const TopBanner(gap: 32),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, room) {
                      const edge = 14.0;
                      // Larger cards on a tablet, but always several in a row.
                      final least = (MediaQuery.sizeOf(context).shortestSide *
                              .20)
                          .clamp(124.0, 180.0);
                      final columns =
                          (room.maxWidth / least).floor().clamp(2, 9);
                      return GridView.builder(
                        key: const PageStorageKey('paintings'),
                        padding: EdgeInsets.fromLTRB(edge, 4, edge,
                            20 + MediaQuery.paddingOf(context).bottom),
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: Touch.gap,
                          mainAxisSpacing: Touch.gap,
                        ),
                        itemCount: animals.length,
                        itemBuilder: (context, i) => _PaintCard(
                          animal: animals[i],
                          painted: painted.contains(animals[i].name),
                          onTap: () => openPage(
                              context, PaintPage(animal: animals[i]),
                              thenBreak: true),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PaintCard extends StatelessWidget {
  const _PaintCard({
    required this.animal,
    required this.painted,
    required this.onTap,
  });

  final Animal animal;
  final bool painted;
  final VoidCallback onTap;

  static const Color _blank = Color(0xFFEDE6DA);

  @override
  Widget build(BuildContext context) => Stirs(
        child: Pressable(
          semanticLabel: '${animal.name.tr()}, '
              '${(painted ? 'painted' : 'not_painted').tr()}',
          onTap: onTap,
          child: TouchFrame(
            ground: painted ? Scene.of(animal).look.ground : _blank,
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: FilledAnimal(animal, filter: painted ? null : paleAnimal),
            ),
          ),
        ),
      );
}
