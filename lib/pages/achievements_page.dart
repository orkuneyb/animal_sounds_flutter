import 'package:animal_sounds_flutter/models/achievement.dart';
import 'package:animal_sounds_flutter/nature/fill_bar.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/widgets/rewarded_ad_button.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// The badges: a gold one for what was done, a locked one with a secret for
/// what is still ahead.
class AchievementsPage extends StatefulWidget {
  const AchievementsPage({super.key});

  @override
  State<AchievementsPage> createState() => _AchievementsPageState();
}

class _AchievementsPageState extends State<AchievementsPage> {
  final AdService _adService = AdService();

  /// Tracks which locked achievements have had their hint revealed via ad.
  final Set<String> _revealedHints = {};

  @override
  void initState() {
    super.initState();
    _adService.loadRewardedAd();
  }

  @override
  Widget build(BuildContext context) {
    final badges = context.watch<AchievementProvider>().achievements;
    return PaperPage(
      title: 'achievements'.tr(),
      child: LayoutBuilder(
        builder: (context, room) {
          final columns = room.maxWidth > 700 ? 2 : 1;
          return PaperScroll(
            width: columns == 2 ? 1000 : 620,
            children: [
              _buildCount(badges),
              for (var first = 0; first < badges.length; first += columns) ...[
                const SizedBox(height: 14),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = first; i < first + columns; i++) ...[
                        if (i > first) const SizedBox(width: 14),
                        Expanded(
                          child: i < badges.length
                              ? _buildBadge(badges[i])
                              : const SizedBox(),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildCount(List<Achievement> badges) {
    final done = badges.where((badge) => badge.isUnlocked).length;
    return PaperSheet(
      seed: 3,
      child: Row(
        children: [
          const Icon(Icons.emoji_events_rounded,
              color: Tones.pawDark, size: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$done / ${badges.length}', style: inkText(24)),
                const SizedBox(height: 4),
                FillBar(badges.isEmpty ? 0 : done / badges.length),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(Achievement badge) {
    final revealed = _revealedHints.contains(badge.id);
    final what = badge.description.tr(args: ['${badge.maxProgress}']);
    return PaperTile(
      key: ValueKey(badge.id),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Row(
        children: [
          _Medal(badge),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(badge.title.tr(), style: inkText(17)),
                Text(
                  badge.isUnlocked
                      ? what
                      : revealed
                          ? '${'achievement_hint_prefix'.tr()}$what'
                          : '???',
                  style: readText(14),
                ),
                if (!badge.isUnlocked && badge.maxProgress > 1) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(child: FillBar(badge.progressPercent)),
                      const SizedBox(width: 8),
                      Text('${badge.progress}/${badge.maxProgress}',
                          style: inkText(13, color: KraftPaper.ink)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (!badge.isUnlocked && !revealed) ...[
            const SizedBox(width: 10),
            RewardedAdButton(
              compact: true,
              rewardDescription: 'watch_ad_achievement_hint'.tr(),
              placement: 'achievement_hint',
              onRewardEarned: (_) =>
                  setState(() => _revealedHints.add(badge.id)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Gold once it is won, bare wood with a lock until then.
class _Medal extends StatelessWidget {
  const _Medal(this.badge);

  final Achievement badge;

  @override
  Widget build(BuildContext context) {
    final won = badge.isUnlocked;
    return SizedBox.square(
      dimension: 54,
      child: Stack(
        children: [
          Container(
            margin: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: won ? Tones.gold : FillBar.groove,
              border: Border.all(
                  color: won ? Tones.plankDark : KraftPaper.faint, width: 2.5),
            ),
            child: Center(
              child: Icon(badge.iconData,
                  size: 28, color: won ? Tones.bark : KraftPaper.pencil),
            ),
          ),
          if (!won)
            const PositionedDirectional(
              end: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                    color: Tones.plankDark, shape: BoxShape.circle),
                child: Padding(
                  padding: EdgeInsets.all(3),
                  child:
                      Icon(Icons.lock_rounded, size: 13, color: Tones.carved),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
