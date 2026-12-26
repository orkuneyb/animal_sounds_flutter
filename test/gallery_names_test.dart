import 'package:animal_sounds_flutter/models/coloring_data.dart';
import 'package:animal_sounds_flutter/pages/gallery_page.dart';
import 'package:animal_sounds_flutter/providers/coloring_provider.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'layout_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final language in languages) {
    testWidgets('the name below a painting is whole and can be read '
        'on the smallest phone in $language', (tester) async {
      await pumpPage(tester, const GalleryPage(),
          language: language, width: 320, height: 30000);
      final gallery = tester
          .element(find.byType(GalleryPage))
          .read<ColoringProvider>()
        ..setPaintingsForTesting([
          for (final animal in AnimalRepository.animals)
            SavedPainting(
              filePath: 'none',
              animalName: animal.name,
              createdAt: DateTime(2026),
            ),
        ]);
      expect(gallery.savedPaintings, isNotEmpty);
      await tester.pump(const Duration(seconds: 1));

      final small = <String>[];
      for (final animal in AnimalRepository.animals) {
        final name = find.text(animal.name.tr()).first;
        final text = tester.widget<Text>(name);
        expect(text.maxLines, isNull);
        final box = tester.renderObject<RenderBox>(name);
        // The print lies a little crooked, so its upper edge is measured.
        final edge = box.localToGlobal(Offset(box.size.width, 0)) -
            box.localToGlobal(Offset.zero);
        final size =
            text.style!.fontSize! * edge.distance / box.size.width;
        if (size < 12) small.add('${animal.name.tr()} $size');
      }
      expect(small, isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
  }
}
