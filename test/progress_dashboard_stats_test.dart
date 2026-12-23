import 'package:animal_sounds_flutter/models/quiz_score.dart';
import 'package:animal_sounds_flutter/providers/achievement_provider.dart';
import 'package:animal_sounds_flutter/providers/challenge_provider.dart';
import 'package:animal_sounds_flutter/providers/discovery_provider.dart';
import 'package:animal_sounds_flutter/providers/favorites_provider.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/providers/progress_wiring.dart';
import 'package:animal_sounds_flutter/providers/quiz_provider.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Providers load from SharedPreferences in their constructors.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

typedef Wired = ({
  FavoritesProvider favorites,
  QuizProvider quiz,
  UsageStatsProvider stats,
});

Future<Wired> openApp() async {
  final favorites = FavoritesProvider();
  final quiz = QuizProvider();
  final stats = UsageStatsProvider();
  wireProgress(
    achievements: AchievementProvider(),
    challenges: ChallengeProvider(),
    favorites: favorites,
    discovery: DiscoveryProvider(),
    quiz: quiz,
    game: GameProvider(),
    usageStats: stats,
  );
  await settle();
  return (favorites: favorites, quiz: quiz, stats: stats);
}

QuizScore score(int correct) => QuizScore(
      correctAnswers: correct,
      totalQuestions: 5,
      dateTime: DateTime(2026, 11, 15),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // GameProvider owns an AudioPlayer; answer its channels with nothing.
    for (final name in const [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
  });

  test('finished quizzes reach the parent dashboard', () async {
    final app = await openApp();
    await app.quiz.saveScore(score(5));
    await app.quiz.saveScore(score(2));
    await settle();

    expect(app.stats.quizzesCompleted, 2);
    expect(app.stats.getQuizAverage(), 3.5);
    expect(app.stats.getWeeklyActivity().last, 2);
  });

  test('the favourite count follows the list', () async {
    final app = await openApp();
    await app.favorites.toggleFavorite(0);
    await app.favorites.toggleFavorite(3);
    await app.favorites.toggleFavorite(0);
    await settle();
    expect(app.stats.favoriteCount, 1);

    app.favorites.clearFavorites();
    await settle();
    expect(app.stats.favoriteCount, 0);
  });

  test('favourites from before the update are counted at start', () async {
    final first = await openApp();
    await first.favorites.toggleFavorite(0);
    await first.favorites.toggleFavorite(3);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('stats_favorite_count');

    expect((await openApp()).stats.favoriteCount, 2);
  });

  test('a stats reset does not hide favourites that still exist', () async {
    final app = await openApp();
    await app.favorites.toggleFavorite(0);
    await app.quiz.saveScore(score(5));
    await settle();

    await app.stats.resetAll();

    expect(app.stats.quizzesCompleted, 0);
    expect(app.stats.favoriteCount, 1);
  });
}
