import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../models/animal.dart';
import '../services/analytics_service.dart';
import 'achievement_provider.dart';
import 'challenge_provider.dart';
import 'discovery_provider.dart';
import 'usage_stats_provider.dart';

/// Counts a listen to [animal] for discovery, statistics, badges and
/// challenges. A tap into a sound that still plays starts it again and is the
/// same listen: whoever calls this leaves it out.
void countListen(BuildContext context, Animal animal) {
  final discovery = context.read<DiscoveryProvider>();
  final achievements = context.read<AchievementProvider>();

  AnalyticsService().soundPlayed(animal.name);
  discovery.markSoundListened(animal.index);
  context.read<UsageStatsProvider>().incrementSoundsListened(animal.index);
  achievements.incrementProgress('first_sound', 1);
  achievements.incrementProgress('sound_explorer', 1);
  // "Listen to every animal" counts distinct animals, not listens.
  achievements.setProgress('sound_master', discovery.soundListenedCount);
  achievements.incrementProgress('repeat_listener', 1);
  achievements.incrementProgress('sound_marathon', 1);
  context
      .read<ChallengeProvider>()
      .recordEvent('listen', animalId: animal.index);
}
