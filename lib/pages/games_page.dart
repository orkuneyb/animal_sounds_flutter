import 'dart:math';

import 'package:animal_sounds_flutter/games/game_board.dart';
import 'package:animal_sounds_flutter/nature/home_look.dart';
import 'package:animal_sounds_flutter/nature/wooden_header.dart';
import 'package:animal_sounds_flutter/models/animal_traits.dart';
import 'package:animal_sounds_flutter/pages/coloring_page.dart';
import 'package:animal_sounds_flutter/pages/compare_page.dart';
import 'package:animal_sounds_flutter/pages/quiz_start_page.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_breaks.dart';
import 'package:animal_sounds_flutter/widgets/page_banner.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// The four games on a meadow.
class GamesPage extends StatelessWidget {
  const GamesPage({super.key});

  /// The space between two boards: a finger that misses one hits none.
  static const double _gap = 16;

  /// Opens [page], unless an ad is about to cover the list: the way out of a
  /// game is one of the two places for one.
  void _open(BuildContext context, Widget Function() page) {
    if (context.read<AdBreaks>().adOpens) return;
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page()));
  }

  static ColoringPage _anyAnimal() => ColoringPage(
        animal: AnimalRepository
            .animals[Random().nextInt(AnimalRepository.animals.length)],
      );

  @override
  Widget build(BuildContext context) {
    final look = HomeLook.of(AnimalHome.meadow);
    final boards = [
      for (final (kind, word, page) in <(GameKind, String, Widget Function())>[
        (GameKind.quiz, 'game_quiz', () => const QuizStartPage()),
        (GameKind.soundGuess, 'game_sound_guess', () => const SoundGuessGamePage()),
        (GameKind.compare, 'game_compare', () => const ComparePage()),
        (GameKind.coloring, 'game_coloring', _anyAnimal),
      ])
        GameBoard(
          kind: kind,
          title: word.tr(),
          explanation: '${word}_desc'.tr(),
          onTap: () => _open(context, page),
        ),
    ];
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [look.sky, look.haze, look.ground, look.shade],
            stops: const [0, .30, .34, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              WoodenHeader('tab_games'.tr()),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, room) => _buildBoards(boards, room.biggest),
                ),
              ),
              const PageBanner(),
            ],
          ),
        ),
      ),
    );
  }

  /// Two by two, or all in a row where the screen is low. They fill the
  /// room there is; where it is too small they scroll.
  Widget _buildBoards(List<GameBoard> boards, Size room) {
    final columns = room.width > room.height * 1.5 ? 4 : 2;
    final rows = boards.length ~/ columns;
    final wide = min(room.width - 2 * _gap, 1100.0);
    final high = room.height - 2 * _gap;
    final board = Size(
      (wide - (columns - 1) * _gap) / columns,
      ((high - (rows - 1) * _gap) / rows),
    );
    // Neither a slit nor a tower.
    final height = board.height
        .clamp(min<double>(board.width * .80, 150.0), board.width * 1.25);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(_gap),
        child: Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final child in boards)
              SizedBox(width: board.width - .01, height: height, child: child),
          ],
        ),
      ),
    );
  }
}
