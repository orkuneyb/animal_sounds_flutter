import 'dart:io';
import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/services/purchase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../test/audio_fakes.dart';
import '../test/fakes/fake_phone.dart';
import '../test/layout_harness.dart';

/// Takes pictures of pages without a phone, to look at them in several
/// languages. Used by the files next to it, which are run like tests:
///
///     flutter test tool/screens.dart
///
/// The pictures land in build/screens. Windows' own fonts stand in for the
/// Arabic and Hindi letters that Android brings along.
const screenLanguages = ['tr-TR', 'ar-SA', 'hi-IN'];

const _letters = {
  'ar-SA': 'C:/Windows/Fonts/segoeuib.ttf',
  'hi-IN': 'C:/Windows/Fonts/Nirmala.ttc',
};

Future<void> _load(String family, String file) async {
  final bytes = File(file).readAsBytesSync();
  await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes))))
      .load();
}

/// One run holds one language: a font once loaded stays for all of it.
Future<void> loadScreenFonts(String language) async {
  await loadAppFonts();
  // GoogleFonts names this family as the one to fall back to.
  if (_letters[language] case final file?) await _load('Nunito', file);
  final flutter = File(Platform.resolvedExecutable).path.replaceAll(r'\', '/');
  final cache = flutter.substring(0, flutter.indexOf('/bin/cache/') + 11);
  await _load('MaterialIcons',
      '${cache}artifacts/material_fonts/materialicons-regular.otf');
}

/// Shows [page] and writes it to [file], or build/screens/[name]-[language].png.
/// [then] can press something before the picture is taken. [painted] are the
/// pictures that no Image widget shows, because a painter draws them. [saved]
/// is the progress of the child, [clock] its day, [top] the height of the
/// status bar. A phone draws the ads itself, so with [ads] a grey box stands
/// where the banner is.
Future<void> takeScreen(
  WidgetTester tester,
  String name,
  Widget page, {
  required String language,
  double width = 360,
  double height = 760,
  double pixelRatio = 2,
  Future<void> Function()? then,
  Iterable<String> painted = const [],
  Map<String, Object>? saved,
  double top = 0,
  DateTime Function() clock = DateTime.now,
  String? file,
  bool ads = false,
  PurchaseStore? store,
}) async {
  FakeAudio.install();
  FakePhone.install();
  final inside = GlobalKey();
  await pumpPage(
    tester,
    Builder(
      key: inside,
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: EdgeInsets.only(top: top),
          viewPadding: EdgeInsets.only(top: top),
        ),
        child: page,
      ),
    ),
    language: language,
    width: width,
    height: height,
    saved: saved,
    clock: clock,
    adsRemoved: !ads,
    store: store,
  );
  await then?.call();
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate().toList()) {
      await precacheImage((element.widget as Image).image, element);
    }
    for (final asset in painted) {
      await precacheImage(AssetImage(asset), inside.currentContext!);
    }
  });
  // The stickers of the album load their pictures themselves.
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)));
    await tester.pump(const Duration(milliseconds: 50));
  }
  // All of the screen, with the windows that lie on the page.
  final screen = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    var image = await screen.toImage(
        Offset.zero & tester.view.physicalSize,
        pixelRatio: pixelRatio / tester.view.devicePixelRatio);
    for (final banner in find.byType(AdWidget).evaluate()) {
      image = await _withBox(
          image, tester.getRect(find.byWidget(banner.widget)), pixelRatio);
    }
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(file ?? 'build/screens/$name-$language.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<ui.Image> _withBox(ui.Image page, Rect place, double pixelRatio) {
  final recorder = ui.PictureRecorder();
  final box = Rect.fromLTRB(place.left * pixelRatio, place.top * pixelRatio,
      place.right * pixelRatio, place.bottom * pixelRatio);
  final text = TextPainter(
    text: TextSpan(
      text: 'AD ${place.width.round()} x ${place.height.round()}',
      style: TextStyle(
          fontFamily: 'Nunito_800',
          fontSize: 16 * pixelRatio,
          color: Colors.white),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final canvas = Canvas(recorder)
    ..drawImage(page, Offset.zero, Paint())
    ..drawRect(box, Paint()..color = const Color(0xFF5A6472));
  text.paint(canvas,
      box.center - Offset(text.width / 2, text.height / 2));
  return recorder.endRecording().toImage(page.width, page.height);
}
