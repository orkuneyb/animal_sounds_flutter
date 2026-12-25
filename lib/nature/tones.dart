import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// The few colours that everything wooden and leafy in the app is made of.
abstract final class Tones {
  static const Color bark = Color(0xFF4A2A14);
  static const Color plank = Color(0xFFA0602B);
  static const Color plankLight = Color(0xFFC98645);
  static const Color plankDark = Color(0xFF7C4620);

  /// Letters cut into a plank.
  static const Color carved = Color(0xFFFFF3D6);

  /// The cut face of a log.
  static const Color heartwood = Color(0xFFF0CB93);
  static const Color ring = Color(0x55B47A3E);

  /// The paw is the one thing that makes an animal call.
  static const Color paw = Color(0xFFF2761B);
  static const Color pawDark = Color(0xFFC5520A);

  static const Color leaf = Color(0xFF4E9A35);
  static const Color leafDark = Color(0xFF2F6E25);
  static const Color berry = Color(0xFFD8352F);

  /// For what is wrong or cannot be taken back, also in small letters.
  static const Color berryDark = Color(0xFFA8241F);

  /// Stars and medals. On paper it needs a dark rim.
  static const Color gold = Color(0xFFF6B92B);

  /// The shadow of a thing that stands on the ground.
  static const Color shadow = Color(0x40201005);
}

/// Letters cut into wood, [size] pixels high. [relief] adds the dark lower
/// edge that makes them look cut.
TextStyle carvedText(
  double size, {
  Color color = Tones.carved,
  bool relief = true,
}) =>
    GoogleFonts.nunito(
      fontSize: size,
      fontWeight: FontWeight.w900,
      height: 1.2,
      color: color,
      shadows: relief
          ? const [Shadow(color: Color(0xAA3A1E0B), offset: Offset(0, 1.6))]
          : null,
    );
