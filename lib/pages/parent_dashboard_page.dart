import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../nature/fill_bar.dart';
import '../nature/paper.dart';
import '../nature/paper_page.dart';
import '../nature/paper_rows.dart';
import '../nature/question.dart';
import '../nature/tones.dart';
import '../providers/rating_invite_provider.dart';
import '../providers/usage_stats_provider.dart';
import '../repositories/animal_repository.dart';
import '../services/analytics_service.dart';
import '../services/external_links.dart';
import '../services/share_service.dart';
import '../widgets/animal_picture.dart';
import '../widgets/link_failed_message.dart';
import '../widgets/more_apps_card.dart';
import '../widgets/rating_invite_card.dart';
import '../widgets/whole_words.dart';
import 'settings.dart';

/// What the child did, for the parents: how much, which animals, on which
/// days, and what a parent can do. Accessed only after passing the parent
/// gate.
class ParentDashboardPage extends StatefulWidget {
  const ParentDashboardPage({super.key});

  @override
  State<ParentDashboardPage> createState() => _ParentDashboardPageState();
}

class _ParentDashboardPageState extends State<ParentDashboardPage> {
  @override
  void initState() {
    super.initState();
    // It stands on top there and is seen with the first frame.
    context.read<RatingInviteProvider>()
      ..pageAppears(RatingInvitePlace.parentDashboard)
      ..seen();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AnalyticsService().parentDashboardOpened();
    });
  }

  @override
  Widget build(BuildContext context) {
    final inviteOpen = context.select((RatingInviteProvider invite) =>
        invite.isOpenAt(RatingInvitePlace.parentDashboard));
    final stats = context.watch<UsageStatsProvider>();
    const gap = SizedBox(height: 24);
    return PaperPage(
      title: 'parent_dashboard'.tr(),
      child: PaperScroll(children: [
        if (inviteOpen) ...[const RatingInviteCard(behindGate: true), gap],
        PaperHeading('dashboard_overview'.tr()),
        _Overview(stats),
        gap,
        PaperHeading('dashboard_learning_progress'.tr()),
        _LearningProgress(stats),
        gap,
        PaperHeading('dashboard_popular_animals'.tr()),
        _PopularAnimals(stats),
        gap,
        PaperHeading('dashboard_weekly_activity'.tr()),
        _WeeklyActivity(stats),
        gap,
        PaperHeading('dashboard_quick_actions'.tr()),
        const _QuickActions(),
        if (MoreAppsCard.canOpen) ...[
          gap,
          PaperHeading('more_apps_title'.tr()),
          const MoreAppsCard(),
        ],
      ]),
    );
  }
}

/// Four numbers, two in a row and on a wide screen all four. All are as high
/// as the one with the longest words.
class _Overview extends StatelessWidget {
  const _Overview(this.stats);

  final UsageStatsProvider stats;

  @override
  Widget build(BuildContext context) {
    final numbers = [
      _Number(Icons.headphones_rounded, const Color(0xFF1F5F96),
          'dashboard_sounds_listened', stats.soundsListened),
      _Number(Icons.quiz_rounded, Tones.leafDark,
          'dashboard_quizzes_completed', stats.quizzesCompleted),
      _Number(Icons.search_rounded, Tones.pawDark,
          'dashboard_animals_discovered', stats.animalsDiscovered),
      _Number(Icons.phone_android_rounded, Tones.plankDark,
          'dashboard_app_opens', stats.appOpens),
    ];
    return LayoutBuilder(builder: (context, room) {
      final inRow = room.maxWidth < 520 ? 2 : 4;
      return Column(
        children: [
          for (var i = 0; i < numbers.length; i += inRow) ...[
            if (i > 0) const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = i; j < i + inRow; j++) ...[
                    if (j > i) const SizedBox(width: 12),
                    Expanded(child: numbers[j]),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    });
  }
}

class _Number extends StatelessWidget {
  const _Number(this.icon, this.color, this.words, this.value);

  final IconData icon;
  final Color color;

  /// The key of the words below it.
  final String words;
  final int value;

  @override
  Widget build(BuildContext context) => PaperTile(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 26, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('$value', style: inkText(24)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            WholeWords(words.tr(), style: readText(14)),
          ],
        ),
      );
}

class _LearningProgress extends StatelessWidget {
  const _LearningProgress(this.stats);

  final UsageStatsProvider stats;

  @override
  Widget build(BuildContext context) {
    final total = AnimalRepository.animals.length;
    final explored = stats.animalsDiscovered;
    return PaperSheet(
      seed: 3,
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'dashboard_animals_explored'
                .tr(namedArgs: {'count': '$explored', 'total': '$total'}),
            style: inkText(17),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: FillBar(explored / total, height: 14)),
              const SizedBox(width: 10),
              Text('$explored/$total',
                  style: inkText(16, color: Tones.leafDark)),
            ],
          ),
          const SizedBox(height: 12),
          _line(
            Icons.quiz_rounded,
            Tones.leafDark,
            'dashboard_quiz_average'.tr(namedArgs: {
              'score': stats.getQuizAverage().toStringAsFixed(1),
            }),
          ),
          _line(
            Icons.favorite_rounded,
            Tones.berryDark,
            'dashboard_favorites_count'
                .tr(namedArgs: {'count': '${stats.favoriteCount}'}),
          ),
        ],
      ),
    );
  }

  Widget _line(IconData icon, Color color, String words) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(width: 10),
            Expanded(child: WholeWords(words, style: readText(15))),
          ],
        ),
      );
}

/// The animals that were heard most, with how often next to each other.
class _PopularAnimals extends StatelessWidget {
  const _PopularAnimals(this.stats);

  final UsageStatsProvider stats;

  @override
  Widget build(BuildContext context) {
    final heard = [
      for (final entry in stats.getMostListenedAnimals())
        if (entry.key < AnimalRepository.animals.length) entry,
    ];
    if (heard.isEmpty) {
      return PaperSheet(
        seed: 5,
        padding: const EdgeInsets.fromLTRB(18, 26, 18, 20),
        child: Text('dashboard_no_data'.tr(),
            textAlign: TextAlign.center, style: readText(16)),
      );
    }
    return PaperRows(seed: 5, children: [
      for (final MapEntry(key: id, value: times) in heard)
        ListTile(
          leading: SizedBox.square(
            dimension: 48,
            child: AnimalPicture(AnimalRepository.animals[id].imagePath,
                shownWidth: 48),
          ),
          title: WholeWords(AnimalRepository.animals[id].name.tr(),
              style: inkText(17)),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 4),
            child: FillBar(times / heard.first.value, height: 8),
          ),
          trailing:
              Text('$times', style: inkText(18, color: Tones.leafDark)),
        ),
    ]);
  }
}

/// How much was done on each of the last seven days. Today is the full bar.
class _WeeklyActivity extends StatelessWidget {
  const _WeeklyActivity(this.stats);

  final UsageStatsProvider stats;

  static const double _highest = 100;

  @override
  Widget build(BuildContext context) {
    final activity = stats.getWeeklyActivity();
    final days =
        stats.getWeeklyLabels(Localizations.localeOf(context).toString());
    final most = activity.fold<int>(1, (a, b) => a > b ? a : b);
    return PaperSheet(
      seed: 7,
      padding: const EdgeInsets.fromLTRB(12, 26, 12, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, value) in activity.indexed)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (value > 0) _small('$value'),
                    const SizedBox(height: 4),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      height: (value / most * _highest).clamp(6.0, _highest),
                      decoration: BoxDecoration(
                        color: i == activity.length - 1
                            ? Tones.leafDark
                            : Tones.heartwood,
                        borderRadius: BorderRadius.circular(6),
                        border: i == activity.length - 1
                            ? null
                            : Border.all(color: Tones.plank, width: 1.5),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _small(days[i]),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Arabic has no short names for the days; they shrink to fit.
  Widget _small(String text) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, style: readText(12).copyWith(height: 1.2)),
      );
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) => PaperRows(seed: 4, children: [
        if (ExternalLinks.hasStorePage(ExternalLinks.appPackage)) ...[
          PaperRow(
            Icons.star_outline_rounded,
            title: 'rate_app'.tr(),
            onTap: () => _openStorePage(context),
          ),
          PaperRow(
            Icons.share_rounded,
            title: 'share_app'.tr(),
            onTap: () => ShareService().share(from: _placeOf(context)),
          ),
        ],
        PaperRow(
          Icons.notifications_rounded,
          title: 'dashboard_manage_notifications'.tr(),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
          ),
        ),
        PaperRow(
          Icons.delete_rounded,
          color: Tones.berryDark,
          words: Tones.berryDark,
          title: 'dashboard_reset_stats'.tr(),
          onTap: () => _confirmReset(context),
        ),
      ]);

  /// Where the share window of an iPad points to.
  static Rect? _placeOf(BuildContext context) {
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
  }

  /// The parent gate was passed on the way to this page.
  Future<void> _openStorePage(BuildContext context) async {
    final invite = context.read<RatingInviteProvider>();
    final opened = await ExternalLinks.openStorePage(
      ExternalLinks.appPackage,
      campaign: 'parent_dashboard',
    );
    if (opened) {
      invite.closeForGood();
    } else if (context.mounted) {
      showLinkFailedMessage(
          context, ExternalLinks.storePageUrl(ExternalLinks.appPackage));
    }
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await askOnPaper(
      context,
      title: 'dashboard_reset_confirm_title'.tr(),
      text: 'dashboard_reset_confirm_message'.tr(),
      no: 'cancel'.tr(),
      yes: 'clear'.tr(),
      danger: true,
    );
    if (confirmed && context.mounted) {
      await context.read<UsageStatsProvider>().resetAll();
    }
  }
}
