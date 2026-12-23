import 'package:flutter/material.dart';

/// Every icon a weekly challenge can show. Listed as constants so that icon
/// tree-shaking keeps them in release builds.
const List<IconData> _challengeIcons = [
  // Challenge icons
  Icons.headphones_rounded,
  Icons.quiz_rounded,
  Icons.star_rounded,
  Icons.info_rounded,
  Icons.favorite_rounded,
  Icons.music_note_rounded,
  Icons.explore_rounded,
  Icons.gamepad_rounded,
  Icons.auto_stories_rounded,
  Icons.waves_rounded,
  Icons.psychology_rounded,
  Icons.menu_book_rounded,
  Icons.volume_up_rounded,
  Icons.flutter_dash_rounded,
  Icons.emoji_events_rounded,
  Icons.leaderboard_rounded,
];

/// Maps icon code points to const IconData to avoid non-constant IconData
/// instances that break tree-shaking in release builds.
final Map<int, IconData> _iconMap = {
  for (final icon in _challengeIcons) icon.codePoint: icon,
};

/// Returns a const [IconData] for the given code point.
/// Falls back to [Icons.help_outline_rounded] if the code point is not mapped.
IconData challengeIconFromCodePoint(int codePoint) {
  return _iconMap[codePoint] ?? Icons.help_outline_rounded;
}
