import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:animal_sounds_flutter/front/round_card.dart';
import 'package:animal_sounds_flutter/games/quiz_parts.dart';
import 'package:animal_sounds_flutter/games/score_parts.dart';
import 'package:animal_sounds_flutter/nature/board_button.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/paw.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/nature/wooden_header.dart';
import 'package:animal_sounds_flutter/providers/game_provider.dart';
import 'package:animal_sounds_flutter/services/name_reader.dart';
import 'package:animal_sounds_flutter/widgets/after_rest.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Space between two answer cards.
const double _cardGap = 14;

/// Height of the name under an answer picture, for a card [cardHeight] high.
double _nameHeight(double cardHeight) =>
    math.min((cardHeight * 0.2).clamp(36.0, 64.0), cardHeight * 0.4);

/// How to place the four answers in [space]: two or four next to each other,
/// whichever gives the bigger pictures, and how high each card is.
({int columns, double cardHeight}) _arrangeAnswers(Size space) {
  ({double picture, int columns, double cardHeight}) tryColumns(int columns) {
    final rows = 4 ~/ columns;
    final width = (space.width - _cardGap * (columns - 1)) / columns;
    final height = (space.height - _cardGap * (rows - 1)) / rows;
    final name = _nameHeight(height);
    final picture = math.min(width, height - name);
    // A card is never much higher than its picture and name need.
    return (
      picture: picture,
      columns: columns,
      cardHeight: math.max(0, math.min(height, width + name)),
    );
  }

  final two = tryColumns(2);
  final four = tryColumns(4);
  final best = four.picture > two.picture ? four : two;
  return (columns: best.columns, cardHeight: best.cardHeight);
}

/// The biggest font size, at most [largest], at which [name] fits into
/// [space] on one or two lines without breaking a word.
@visibleForTesting
double fitNameFontSize(
  String name,
  TextStyle style,
  Size space, {
  double largest = 15,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  final painter = TextPainter(
    // Only the size is measured; it is the same in both directions.
    textDirection: ui.TextDirection.ltr,
    textScaler: textScaler,
    maxLines: 2,
  );
  var size = largest;
  for (; size > 6; size -= 0.5) {
    painter
      ..text = TextSpan(text: name, style: style.copyWith(fontSize: size))
      ..layout(maxWidth: space.width);
    if (!painter.didExceedMaxLines &&
        painter.height <= space.height &&
        painter.minIntrinsicWidth <= space.width) {
      break;
    }
  }
  painter.dispose();
  return size;
}

/// An animal calls: which of the four is it? The game goes on until the first
/// wrong answer.
class SoundGuessGamePage extends StatefulWidget {
  const SoundGuessGamePage({super.key});

  @override
  State<SoundGuessGamePage> createState() => _SoundGuessGamePageState();
}

class _SoundGuessGamePageState extends State<SoundGuessGamePage>
    with TickerProviderStateMixin {
  // Kept because dispose may not look anything up in the context.
  late final GameProvider _game;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _scoreController;
  late Animation<double> _scoreAnimation;
  late AnimationController _gameOverController;
  late Animation<Offset> _gameOverSlide;
  late Animation<double> _gameOverFade;

  int _displayScore = 0;
  bool _isProcessing = false;
  int? _selectedIndex;
  bool? _answerResult;

  @override
  void initState() {
    super.initState();
    _game = context.read<GameProvider>();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _scoreController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _scoreAnimation = Tween<double>(begin: 1.0, end: 1.4).animate(
      CurvedAnimation(parent: _scoreController, curve: Curves.elasticOut),
    );

    _gameOverController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _gameOverSlide = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _gameOverController,
      curve: Curves.easeOutCubic,
    ));
    _gameOverFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _gameOverController, curve: Curves.easeIn),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _game.startGame();
      _ask();
    });
  }

  final NameReader _reader = NameReader();

  /// Says once what is asked here, then the first animal calls.
  Future<void> _ask() async {
    final asked = _game.correctAnimal;
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    await _reader.read('quiz_questions.which_animal_sound'.tr(),
        Localizations.localeOf(context).languageCode,
        limit: const Duration(seconds: 6));
    // A child may have been faster than the question.
    if (mounted && _game.correctAnimal == asked && !_touched) {
      _game.playSound();
    }
  }

  bool _touched = false;

  void _hear() {
    _touched = true;
    _reader.stop();
    _game.playSound();
  }

  @override
  void dispose() {
    _reader.dispose();
    _game.stopSound();
    _pulseController.dispose();
    _scoreController.dispose();
    _gameOverController.dispose();
    super.dispose();
  }

  void _onAnswerTap(int index) {
    if (_isProcessing) return;
    _touched = true;
    _reader.stop();

    final provider = _game;
    if (provider.isGameOver) return;

    setState(() {
      _isProcessing = true;
      _selectedIndex = index;
    });

    final isCorrect = provider.checkAnswer(index);

    setState(() {
      _answerResult = isCorrect;
    });

    if (isCorrect) {
      _scoreController.forward().then((_) => _scoreController.reverse());
      setState(() {
        _displayScore = provider.currentScore;
      });

      Future.delayed(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        setState(() {
          _isProcessing = false;
          _selectedIndex = null;
          _answerResult = null;
        });
        provider.pickNextRound();
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) provider.playSound();
        });
      });
    } else {
      _gameOverController.forward();
      setState(() {
        _displayScore = provider.currentScore;
      });
    }
  }

  /// The end of a game is a place for an ad; the next game and its sound wait
  /// for it.
  void _restartGame() =>
      breakThen(context, () => mounted ? _startAgain() : null);

  void _goHome() =>
      breakThen(context, () => mounted ? Navigator.pop(context) : null);

  void _startAgain() {
    final provider = _game;
    _gameOverController.reset();
    setState(() {
      _isProcessing = false;
      _selectedIndex = null;
      _answerResult = null;
      _displayScore = 0;
    });
    provider.startGame();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) provider.playSound();
    });
  }

  @override
  Widget build(BuildContext context) => Consumer<GameProvider>(
        builder: (context, game, _) => PopScope(
          // The back button of the phone leaves a finished game like the one
          // on the page.
          canPop: !game.isGameOver,
          onPopInvokedWithResult: (didPop, _) => didPop ? null : _goHome(),
          child: Stack(
            children: [
              PaperPage(
                title: 'sound_guess_title'.tr(),
                child: LayoutBuilder(
                  builder: (context, room) {
                    // On a low screen the answers need the room more than
                    // the paw and the gaps do.
                    final low = room.maxHeight < 440;
                    return Column(
                      children: [
                        _buildCall(
                          game,
                          size: (room.maxHeight * .19).clamp(68.0, 170.0),
                          low: low,
                        ),
                        SizedBox(height: low ? 10 : 18),
                        Expanded(child: _buildAnswers(game)),
                        SizedBox(height: low ? 8 : 16),
                      ],
                    );
                  },
                ),
              ),
              // It comes over the answers, where a finger may still tap.
              if (game.isGameOver)
                Positioned.fill(child: AfterRest(child: _buildGameOver(game))),
            ],
          ),
        ),
      );

  /// The paw that lets the animal call, between the score and the record.
  Widget _buildCall(GameProvider game,
      {required double size, required bool low}) {
    final slice = WoodenHeader.buttonOn(MediaQuery.sizeOf(context)) * 1.1;
    final words = Text(
      'sound_guess_tap_to_listen'.tr(),
      textAlign: TextAlign.center,
      style: inkText(16),
    );
    final paw = ScaleTransition(
      scale: game.isPlaying ? _pulseAnimation : kAlwaysCompleteAnimation,
      child: Pressable(
        semanticLabel: 'sound_guess_tap_to_listen'.tr(),
        onTap: _hear,
        child: PawFace(
          size: size,
          icon: game.isPlaying
              ? Icons.graphic_eq_rounded
              : Icons.volume_up_rounded,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          children: [
            if (!low) ...[words, const SizedBox(height: 10)],
            Row(
              children: [
                ScaleTransition(
                  scale: _scoreAnimation,
                  child: ScoreSlice(
                    _displayScore,
                    size: slice,
                    label: 'quiz_progress.current_score'
                        .tr(namedArgs: {'score': '$_displayScore'}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      paw,
                      if (low) ...[
                        const SizedBox(width: 16),
                        Flexible(child: words),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ScoreSlice(
                  game.highScore,
                  size: slice,
                  icon: Icons.emoji_events_rounded,
                  label: '${'high_score'.tr()}: ${game.highScore}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnswers(GameProvider game) {
    if (game.currentOptions.isEmpty) return const SizedBox.shrink();
    return AfterRest(
      // The finger may still be tapping the last answer or "Play again".
      key: ObjectKey(game.currentOptions),
      child: _buildOptions(game),
    );
  }

  Widget _buildOptions(GameProvider game) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final (:columns, :cardHeight) = _arrangeAnswers(constraints.biggest);
          final count = game.currentOptions.length;
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var first = 0; first < count; first += columns) ...[
                if (first > 0) const SizedBox(height: _cardGap),
                Flexible(
                  child: SizedBox(
                    height: cardHeight,
                    child: Row(
                      children: [
                        for (var i = first; i < first + columns; i++) ...[
                          if (i > first) const SizedBox(width: _cardGap),
                          Expanded(
                            child: _buildAnswer(
                              game,
                              i,
                              nameHeight: _nameHeight(cardHeight),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  /// A wrong answer also shows which one was right.
  AnswerMark _markOf(GameProvider game, int index) {
    if (_answerResult == null) return AnswerMark.none;
    if (game.currentOptions[index].index == game.correctAnimal?.index) {
      return AnswerMark.right;
    }
    return _selectedIndex == index ? AnswerMark.wrong : AnswerMark.none;
  }

  Widget _buildAnswer(
    GameProvider game,
    int index, {
    required double nameHeight,
  }) {
    final animal = game.currentOptions[index];
    final mark = _markOf(game, index);
    return PaperTile(
      label: animal.name.tr(),
      onTap: () => _onAnswerTap(index),
      color: mark.ground,
      edge: mark.edge,
      child: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
                  child: Image.asset(
                    animal.imagePath,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                ),
              ),
              Container(
                height: nameHeight,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _AnswerName(name: animal.name.tr(), color: mark.ink),
              ),
            ],
          ),
          if (mark.sign != null)
            PositionedDirectional(
              top: 0,
              end: 0,
              child: DecoratedBox(
                decoration:
                    BoxDecoration(color: mark.ground, shape: BoxShape.circle),
                child: Icon(mark.sign, color: mark.ink, size: 36),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGameOver(GameProvider game) => FadeTransition(
        opacity: _gameOverFade,
        child: Material(
          color: Colors.black54,
          child: SafeArea(
            minimum: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: LayoutBuilder(
              builder: (context, room) => Center(
                child: SlideTransition(
                  position: _gameOverSlide,
                  child: _buildResult(
                    game,
                    beside: room.maxHeight < 420 && room.maxWidth > 520,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  /// The words shrink where there is little room, the buttons never do: they
  /// stay in view and big enough for a finger. With [beside] they stand next
  /// to the words.
  Widget _buildResult(GameProvider game, {required bool beside}) {
    final words = FittedBox(fit: BoxFit.scaleDown, child: _buildScore(game));
    final buttons = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BoardButton(
          label: 'play_again'.tr(),
          icon: Icons.replay_rounded,
          onTap: _restartGame,
        ),
        const SizedBox(height: 14),
        BoardButton(
          label: 'sound_guess_go_home'.tr(),
          size: 18,
          seed: 7,
          wood: Wood.plain,
          onTap: _goHome,
        ),
      ],
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: beside ? 580 : 340),
      child: PaperSheet(
        seed: 12,
        padding: const EdgeInsets.all(24),
        child: beside
            ? Row(
                children: [
                  Expanded(child: words),
                  const SizedBox(width: 20),
                  Expanded(child: buttons),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: words),
                  const SizedBox(height: 20),
                  buttons,
                ],
              ),
      ),
    );
  }

  Widget _buildScore(GameProvider game) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('sound_guess_game_over'.tr(), style: inkText(28)),
          const SizedBox(height: 12),
          Text(
            'sound_guess_your_score'.tr(),
            style: inkText(16, color: KraftPaper.ink),
          ),
          Text(
            '${game.currentScore}',
            style: inkText(60).copyWith(height: 1.1),
          ),
          const SizedBox(height: 6),
          Stars(game.starRating),
          if (game.isNewHighScore) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.celebration_rounded,
                    color: Tones.pawDark, size: 26),
                const SizedBox(width: 8),
                Text('sound_guess_new_high_score'.tr(), style: inkText(19)),
              ],
            ),
          ],
        ],
      );
}

/// The name on an answer card, as big as fits without being cut off.
class _AnswerName extends StatelessWidget {
  const _AnswerName({required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Measured alone, so it may take nothing from the page.
        final style = DefaultTextStyle.of(context)
            .style
            .merge(inkText(15, color: color))
            .copyWith(height: 1.15);
        return Text(
          name,
          style: style.copyWith(
            fontSize: fitNameFontSize(
              name,
              style,
              constraints.biggest,
              largest: (constraints.maxHeight * 0.45).clamp(15.0, 24.0),
              textScaler: MediaQuery.textScalerOf(context),
            ),
          ),
          textAlign: TextAlign.center,
          maxLines: 2,
        );
      },
    );
  }
}
