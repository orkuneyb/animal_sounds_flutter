import 'dart:math';

import 'package:animal_sounds_flutter/games/game_board.dart';
import 'package:animal_sounds_flutter/nature/board_button.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/nature/wooden_header.dart';
import 'package:animal_sounds_flutter/pages/quiz_page.dart';
import 'package:animal_sounds_flutter/pages/sound_guess_game_page.dart';
import 'package:animal_sounds_flutter/providers/purchase_provider.dart';
import 'package:animal_sounds_flutter/services/sound_stopper.dart';
import 'package:animal_sounds_flutter/widgets/page_banner.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';

enum GameMode { quiz, soundGuess }

/// Two games to choose from, what the chosen one is about, and the button
/// that starts it.
class QuizStartPage extends StatefulWidget {
  const QuizStartPage({super.key});

  @override
  State<QuizStartPage> createState() => _QuizStartPageState();
}

class _QuizStartPageState extends State<QuizStartPage> {
  final FlutterTts flutterTts = FlutterTts();
  bool _isTtsInitialized = false;

  GameMode _selectedMode = GameMode.quiz;

  bool get _quiz => _selectedMode == GameMode.quiz;
  String get _title => (_quiz ? 'quiz_welcome' : 'sound_guess_title').tr();
  String get _description =>
      (_quiz ? 'quiz_description' : 'sound_guess_description').tr();

  /// The space between two boards: a finger that misses one hits none.
  static const double _gap = 16;

  @override
  void initState() {
    super.initState();
    SoundStopper.add(_silence);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isTtsInitialized) {
      _initTts();
      _isTtsInitialized = true;
    }
  }

  Future<void> _initTts() async {
    await flutterTts.setLanguage(context.locale.languageCode);
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setVolume(1.0);
    await flutterTts.setPitch(1.0);
  }

  /// Stops reading when the app is left.
  void _silence() => flutterTts.stop();

  Future<void> _speak(String text) async {
    await flutterTts.stop();
    await flutterTts.speak(text);
  }

  @override
  void dispose() {
    SoundStopper.remove(_silence);
    flutterTts.stop();
    super.dispose();
  }

  void _navigateToSelectedMode() => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (context) =>
              _quiz ? const QuizPage() : const SoundGuessGamePage(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final adsRemoved = context.watch<PurchaseProvider>().adsRemoved;
    return PaperPage(
      title: _title,
      end: LogButton(
        size: WoodenHeader.buttonOn(MediaQuery.sizeOf(context)),
        icon: Icons.volume_up_rounded,
        color: Tones.pawDark,
        label: _title,
        onTap: () => _speak(_title),
      ),
      banner: true,
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, room) =>
                  // Next to the boards the text needs some width of its own.
                  room.maxWidth >= 600 &&
                          room.maxWidth > room.maxHeight * 1.5
                      ? _buildInARow(room.biggest)
                      : _buildUpright(),
            ),
          ),
          // Start button, in view on every screen. It is large and pressed in
          // a hurry, so the banner is twice as far away as elsewhere.
          Padding(
            padding: EdgeInsets.fromLTRB(
                28, 12, 28, adsRemoved ? 24 : PageBanner.gap),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: BoardButton(
                label: (_quiz ? 'start_quiz' : 'sound_guess_start').tr(),
                icon: Icons.play_arrow_rounded,
                size: 24,
                onTap: _navigateToSelectedMode,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The boards get what the text leaves of the page, so that both are in
  /// view on a low screen, too.
  Widget _buildUpright() => CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: _buildText(),
                ),
              ),
            ),
          ),
          SliverLayoutBuilder(
            builder: (context, sliver) {
              final wide = min(sliver.crossAxisExtent - 2 * _gap, 760.0);
              final side = (wide - _gap) / 2;
              final double left = sliver.viewportMainAxisExtent -
                  sliver.precedingScrollExtent -
                  2 * _gap;
              final double high =
                  left.clamp(min(side * .80, 120.0), side * 1.25);
              return SliverToBoxAdapter(
                child: Container(
                  height: max(left, high) + 2 * _gap,
                  alignment: const Alignment(0, -.4),
                  child: SizedBox(
                    width: wide,
                    height: high,
                    child: Row(children: _buildGames()),
                  ),
                ),
              );
            },
          ),
        ],
      );

  Widget _buildInARow(Size room) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Row(
              children: [
                Expanded(flex: 3, child: _buildText()),
                const SizedBox(width: _gap),
                Expanded(
                  flex: 4,
                  child: SizedBox(
                    height: (room.height - 16).clamp(110.0, 320.0),
                    child: Row(children: _buildGames()),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _buildText() => PaperSheet(
        seed: 3,
        padding: const EdgeInsets.fromLTRB(18, 18, 12, 14),
        child: Row(
          children: [
            Expanded(
              child: Text(_description, style: readText(16, color: Tones.bark)),
            ),
            const SizedBox(width: 8),
            LogButton(
              size: 48,
              icon: Icons.volume_up_rounded,
              color: Tones.pawDark,
              label: _description,
              onTap: () => _speak(_description),
            ),
          ],
        ),
      );

  List<Widget> _buildGames() => [
        for (final (mode, kind, word) in const [
          (GameMode.quiz, GameKind.quiz, 'mode_quiz'),
          (GameMode.soundGuess, GameKind.soundGuess, 'mode_sound_guess'),
        ]) ...[
          if (mode != GameMode.quiz) const SizedBox(width: _gap),
          Expanded(
            child: GameBoard(
              kind: kind,
              title: '${word}_title'.tr(),
              explanation: '${word}_desc'.tr(),
              chosen: mode == _selectedMode,
              onTap: () => setState(() => _selectedMode = mode),
            ),
          ),
        ],
      ];
}
