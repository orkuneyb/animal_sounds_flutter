import 'package:animal_sounds_flutter/models/achievement.dart';
import 'package:animal_sounds_flutter/nature/fill_bar.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/widgets/medal.dart';
import 'package:animal_sounds_flutter/widgets/rewarded_ad_button.dart';
import 'package:animal_sounds_flutter/widgets/whole_words.dart';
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

  /// The badge that got its hint last; it is brought into view.
  final GlobalKey _latest = GlobalKey();
  String? _latestId;

  /// The next badge that is locked and still a secret.
  Achievement? _nextSecret(List<Achievement> badges) => badges
      .where((badge) => !badge.isUnlocked && !_revealedHints.contains(badge.id))
      .firstOrNull;

  /// One button for all badges, at the head of the page: with one on each, a
  /// child who scrolls would touch an ad by chance.
  List<Widget> _buildHint(List<Achievement> badges) {
    if (_nextSecret(badges) == null) return const [];
    return [
      const SizedBox(height: 14),
      Center(
        child: RewardedAdButton(
          rewardDescription: 'watch_ad_achievement_hint'.tr(),
          placement: 'achievement_hint',
          onRewardEarned: (_) => _reveal(),
        ),
      ),
    ];
  }

  void _reveal() {
    final next = _nextSecret(context.read<AchievementProvider>().achievements);
    if (next == null) return;
    setState(() => _revealedHints.add(_latestId = next.id));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _latest.currentContext;
      if (row == null || !row.mounted) return;
      Scrollable.ensureVisible(
        row,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: const Duration(milliseconds: 300),
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _adService.loadRewardedAd();
  }

  @override
  Widget build(BuildContext context) {
    final badges = context.watch<AchievementProvider>().achievements;
    return PaperPage(
      title: 'achievements_title'.tr(),
      child: LayoutBuilder(
        builder: (context, room) {
          final columns = room.maxWidth > 700 ? 2 : 1;
          return PaperScroll(
            width: columns == 2 ? 1000 : 620,
            children: [
              _buildCount(badges),
              ..._buildHint(badges),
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
          const Icon(
            Icons.emoji_events_rounded,
            color: Tones.pawDark,
            size: 44,
          ),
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
      key: badge.id == _latestId ? _latest : ValueKey(badge.id),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Medal(badge),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WholeWords(badge.title.tr(), style: inkText(17)),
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
                      Text(
                        '${badge.progress}/${badge.maxProgress}',
                        style: inkText(13, color: KraftPaper.ink),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
