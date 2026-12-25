import '../services/ad_breaks.dart';
import 'achievement_provider.dart';
import 'challenge_provider.dart';
import 'coloring_provider.dart';
import 'discovery_provider.dart';
import 'favorites_provider.dart';
import 'game_provider.dart';
import 'quiz_provider.dart';
import 'rating_invite_provider.dart';
import 'usage_stats_provider.dart';

/// Connects what the child does (favourites, discoveries, quizzes, games) to
/// collection badges and weekly challenges, to the parent dashboard when
/// [usageStats] is given, to the invitation to rate the app when
/// [ratingInvite] is, and to the full-screen ads when [adBreaks] is. Called
/// once at app start.
void wireProgress({
  required AchievementProvider achievements,
  required ChallengeProvider challenges,
  required FavoritesProvider favorites,
  required DiscoveryProvider discovery,
  required QuizProvider quiz,
  required GameProvider game,
  ColoringProvider? coloring,
  UsageStatsProvider? usageStats,
  RatingInviteProvider? ratingInvite,
  AdBreaks? adBreaks,
}) {
  favorites.onFavoritesChanged = (count, added, animalId) {
    achievements.setProgress('first_favorite', count);
    achievements.setProgress('collector', count);
    achievements.setProgress('super_collector', count);
    if (added) challenges.recordEvent('favorite', animalId: animalId);
  };
  discovery.onAnimalDiscovered = (_) => challenges.recordEvent('discover');
  quiz.onQuizCompleted = (score) {
    usageStats?.incrementQuizzesCompleted(score.correctAnswers);
    challenges.recordEvent(
      'quiz',
      correct: score.correctAnswers,
      total: score.totalQuestions,
      usedHint: score.usedHint,
    );
    ratingInvite?.finishedSomething();
    adBreaks?.gameFinished();
  };
  game.onGameOver = (score) {
    challenges.recordEvent('game', score: score);
    ratingInvite?.finishedSomething();
    adBreaks?.gameFinished();
  };
  coloring?.onPaintingSaved = () => ratingInvite?.finishedSomething();
  usageStats?.onSoundListened = () => ratingInvite?.heardSound();

  // A listener, not onFavoritesChanged: the saved list loads after start-up
  // and clearing it are not toggles, but both change the count.
  if (usageStats != null) {
    favorites.addListener(
        () => usageStats.updateFavoriteCount(favorites.favorites.length));
  }
}
