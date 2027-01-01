import 'dart:io';

import 'package:animal_sounds_flutter/models/coloring_data.dart';
import 'package:animal_sounds_flutter/nature/notice_sheet.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/question.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/providers/coloring_provider.dart';
import 'package:animal_sounds_flutter/stage/animal_photo.dart';
import 'package:animal_sounds_flutter/utils/local_numbers.dart';
import 'package:animal_sounds_flutter/widgets/fitted_name.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// All saved paintings as prints on the paper. A tap shows one large, a long
/// press offers to throw it away.
class GalleryPage extends StatefulWidget {
  const GalleryPage({super.key});

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  /// A print is never wider.
  static const double _widest = 250;

  @override
  void initState() {
    super.initState();
    // Load paintings when opening the gallery.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<ColoringProvider>(context, listen: false);
      if (!provider.isLoaded) {
        provider.loadSavedPaintings();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final gallery = context.watch<ColoringProvider>();
    final paintings = gallery.savedPaintings;
    return PaperPage(
      title: 'gallery_title'.tr(),
      child: !gallery.isLoaded
          ? const Center(child: CircularProgressIndicator())
          : paintings.isEmpty
              ? EmptyPage(NoticeSheet(
                  icon: Icons.brush_rounded,
                  title: 'gallery_empty'.tr(),
                  text: 'gallery_empty_hint'.tr(),
                ))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: _widest,
                    crossAxisSpacing: 18,
                    mainAxisSpacing: 20,
                    childAspectRatio: .74,
                  ),
                  itemCount: paintings.length,
                  itemBuilder: (context, i) => _Painting(
                    paintings[i],
                    onTap: () => _show(paintings[i]),
                    onLongPress: () => _throwAway(paintings[i]),
                  ),
                ),
    );
  }

  void _show(SavedPainting painting) {
    if (!File(painting.filePath).existsSync()) return;
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => _Large(painting)),
    );
  }

  Future<void> _throwAway(SavedPainting painting) async {
    final gallery = context.read<ColoringProvider>();
    final sure = await askOnPaper(
      context,
      title: 'delete_painting_title'.tr(),
      text: 'delete_painting_message'.tr(),
      no: 'cancel'.tr(),
      yes: 'delete'.tr(),
      danger: true,
    );
    if (sure) gallery.deletePainting(painting.filePath);
  }
}

String _nameOf(SavedPainting painting) =>
    (painting.animalName.isEmpty ? 'painting' : painting.animalName).tr();

class _Painting extends StatelessWidget {
  const _Painting(this.painting,
      {required this.onTap, required this.onLongPress});

  final SavedPainting painting;
  final VoidCallback onTap, onLongPress;

  @override
  Widget build(BuildContext context) {
    final file = File(painting.filePath);
    final date = localMoment(painting.createdAt, context.locale.toString());
    return GestureDetector(
      onLongPress: onLongPress,
      child: Pressable(
        semanticLabel: '${_nameOf(painting)}, $date',
        onTap: onTap,
        child: PhotoPrint.blank(
          file.existsSync()
              // The file is three times as large as the page it was made on.
              ? Image.file(file,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const _Broken(),
                  cacheWidth: (_GalleryPageState._widest *
                          MediaQuery.devicePixelRatioOf(context))
                      .ceil())
              : const _Broken(),
          fills: true,
          below: [
            // Room for two lines of a long name.
            SizedBox(
              height: 30,
              child: FittedName(_nameOf(painting), style: inkText(16)),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(date, style: readText(13)),
            ),
          ],
        ),
      ),
    );
  }
}

/// One painting as large as the screen, to look at closely with two fingers.
class _Large extends StatelessWidget {
  const _Large(this.painting);

  final SavedPainting painting;

  @override
  Widget build(BuildContext context) => PaperPage(
        title: _nameOf(painting),
        lowHeader: true,
        child: InteractiveViewer(
          minScale: .5,
          maxScale: 3,
          child: SizedBox.expand(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
              child: Image.file(File(painting.filePath),
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const _Broken()),
            ),
          ),
        ),
      );
}

/// Stands for a painting that cannot be shown.
class _Broken extends StatelessWidget {
  const _Broken();

  @override
  Widget build(BuildContext context) => const ColoredBox(
        color: SheetPainter.color,
        child: Center(
          child:
              Icon(Icons.broken_image_rounded, size: 44, color: Tones.plank),
        ),
      );
}
