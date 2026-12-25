import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'fill_bar.dart';
import 'paper.dart';
import 'tones.dart';

/// Dresses everything that Material draws itself, above all the windows,
/// in the paper and the colours of the app.
ThemeData natureTheme() {
  const least = Size(48, 48);
  const colors = ColorScheme(
    brightness: Brightness.light,
    primary: Tones.leafDark,
    onPrimary: Colors.white,
    secondary: Tones.plankDark,
    onSecondary: Tones.carved,
    error: Tones.berryDark,
    onError: Colors.white,
    surface: SheetPainter.color,
    onSurface: Tones.bark,
    onSurfaceVariant: KraftPaper.ink,
    surfaceContainerHighest: FillBar.groove,
    outline: Tones.plankDark,
    outlineVariant: KraftPaper.faint,
    surfaceTint: Colors.transparent,
  );
  // Thin letters do not go with those of the app. Material takes these sizes
  // for the About window and the list of licences.
  final plain = GoogleFonts.nunitoTextTheme()
      .apply(bodyColor: Tones.bark, displayColor: Tones.bark);
  final letters = plain.copyWith(
    headlineSmall: inkText(22),
    titleLarge: inkText(21),
    bodyMedium: plain.bodyMedium!.copyWith(fontWeight: FontWeight.w700),
    bodySmall: plain.bodySmall!.copyWith(fontWeight: FontWeight.w700),
  );
  final round = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(PaperTile.radius));
  final word = inkText(16);
  const inset = EdgeInsets.symmetric(horizontal: 18, vertical: 10);

  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    textTheme: letters,
    scaffoldBackgroundColor: KraftPaper.color,
    iconTheme: const IconThemeData(color: Tones.bark, size: 24),
    appBarTheme: AppBarTheme(
      backgroundColor: KraftPaper.color,
      foregroundColor: Tones.bark,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: inkText(21),
    ),
    cardColor: SheetPainter.color,
    dividerTheme: const DividerThemeData(color: FillBar.groove, thickness: 1.5),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Tones.leafDark,
        foregroundColor: Colors.white,
        disabledBackgroundColor: FillBar.groove,
        disabledForegroundColor: KraftPaper.ink,
        minimumSize: least,
        padding: inset,
        shape: round,
        textStyle: word,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Tones.bark,
        minimumSize: least,
        padding: inset,
        shape: round,
        side: const BorderSide(color: Tones.plankDark, width: 2),
        textStyle: word,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Tones.bark,
        minimumSize: least,
        padding: inset,
        shape: round,
        textStyle: word,
      ),
    ),
    listTileTheme: ListTileThemeData(
      minTileHeight: 60,
      iconColor: Tones.bark,
      shape: round,
      titleTextStyle: inkText(17),
      subtitleTextStyle: readText(14),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: Tones.leafDark,
      linearTrackColor: FillBar.groove,
      circularTrackColor: FillBar.groove,
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: Tones.leafDark,
      inactiveTrackColor: FillBar.groove,
      thumbColor: Tones.leafDark,
      overlayColor: Color(0x222F6E25),
      trackHeight: 8,
      trackShape: RoundedRectSliderTrackShape(),
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 12, elevation: 0),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: SheetPainter.color,
      elevation: 0,
      shape: const TornPaper(),
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
      titleTextStyle: inkText(21),
      contentTextStyle: readText(16),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: SheetPainter.color,
      elevation: 0,
      shape: TornPaper(untilEdge: true),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Tones.bark,
      contentTextStyle: inkText(16, color: Tones.carved),
      actionTextColor: Tones.heartwood,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: round,
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: SheetPainter.color,
      elevation: 0,
      shape: const TornPaper(),
      helpTextStyle: inkText(16),
      hourMinuteTextStyle: inkText(44),
      dialTextStyle: inkText(16),
      dayPeriodTextStyle: inkText(16),
      dialBackgroundColor: Tones.heartwood,
      dialHandColor: Tones.leafDark,
      hourMinuteColor: WidgetStateColor.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? Tones.heartwood
              : FillBar.groove),
      hourMinuteTextColor: Tones.bark,
      dayPeriodColor: WidgetStateColor.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? Tones.heartwood
              : Colors.transparent),
      dayPeriodTextColor: Tones.bark,
      entryModeIconColor: Tones.bark,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
          color: Tones.bark, borderRadius: BorderRadius.circular(8)),
      textStyle: inkText(14, color: Tones.carved),
    ),
  );
}
