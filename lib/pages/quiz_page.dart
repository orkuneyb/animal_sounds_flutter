import 'dart:async';

import 'package:animal_sounds_flutter/front/round_card.dart';
import 'package:animal_sounds_flutter/games/quiz_parts.dart';
import 'package:animal_sounds_flutter/games/quiz_results.dart';
import 'package:animal_sounds_flutter/games/score_parts.dart';
import 'package:animal_sounds_flutter/models/quiz_question.dart';
import 'package:animal_sounds_flutter/models/quiz_score.dart';
import 'package:animal_sounds_flutter/nature/note.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/nature/wooden_header.dart';
import 'package:animal_sounds_flutter/providers/quiz_provider.dart';
import 'package:animal_sounds_flutter/repositories/quiz_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/name_reader.dart';
import 'package:animal_sounds_flutter/services/sound_player.dart';
import 'package:animal_sounds_flutter/services/sound_stopper.dart';
import 'package:animal_sounds_flutter/widgets/after_rest.dart';
import 'package:animal_sounds_flutter/widgets/rewarded_ad_button.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Five questions, one after the other, and the results at the end.
class QuizPage extends StatefulWidget {
  const QuizPage({super.key});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  int _currentQuestionIndex = 0;
  int _score = 0;
  bool _isAnswered = false;
  late List<QuizQuestion> questions;
  String? selectedAnswer;
  final SoundPlayer _soundPlayer = SoundPlayer();
  final NameReader _reader = NameReader();
  bool _isStarted = false;
  final AdService _adService = AdService();

  /// Number of the newest speech or sound asked for. One that is still
  /// waiting its turn sees here that it was replaced or silenced.
  int _audioRequest = 0;

  /// Moves on to the next question a moment after an answer.
  Timer? _advanceTimer;

  /// True from the tap on an ad button until the ad is gone; the question
  /// then takes no answers.
  bool _adRunning = false;

  // Rewarded ad state
  bool _hintUsed = false;

  /// True once any question of the running quiz used a hint.
  bool _hintUsedInQuiz = false;
  Set<int> _eliminatedOptions = {};
  bool _extraLifeUsed = false;
  bool _showExtraLifeOption = false;

  /// Speaks [text] in place of whatever is spoken or played now.
  void _speak(String text) {
    _silence();
    _read(text);
  }

  /// Completes once [text] was read or something else took its place.
  Future<void> _read(String text) =>
      _reader.read(text, context.locale.languageCode,
          limit: const Duration(seconds: 12));

  /// Reads the question aloud as soon as it is there, and lets the animal of a
  /// question about a sound call: a child who cannot read plays, too.
  Future<void> _present() async {
    final request = ++_audioRequest;
    final question = questions[_currentQuestionIndex];
    bool over() => !mounted || request != _audioRequest;
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (over()) return;
    await _read(question.question);
    if (over()) return;
    final sound = question.soundPath;
    if (question.asksSound && sound != null) await _soundPlayer.play(sound);
  }

  /// Stops speech and sound, also those about to start.
  void _silence() {
    _audioRequest++;
    _reader.stop();
    _soundPlayer.stop();
  }

  @override
  void initState() {
    super.initState();
    SoundStopper.add(_silence);

    // Pre-load rewarded ad
    _adService.loadRewardedAd();
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    SoundStopper.remove(_silence);
    _silence();
    _reader.dispose();
    _soundPlayer.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Also called when the phone is turned: the quiz goes on then.
    if (_isStarted) return;
    _isStarted = true;

    questions = QuizRepository.getQuestions(context);
    questions.shuffle();
    questions = questions.take(5).toList();
    _present();
  }

  @override
  Widget build(BuildContext context) => PaperPage(
        title: 'quiz'.tr(),
        end: ScoreSlice(
          _score,
          size: WoodenHeader.buttonOn(MediaQuery.sizeOf(context)),
          label:
              'quiz_progress.current_score'.tr(namedArgs: {'score': '$_score'}),
        ),
        child: LayoutBuilder(
          builder: (context, room) {
            // Lying down, the answers stand next to the question.
            final wide = room.maxWidth > 600 && room.maxWidth > room.maxHeight;
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 1000 : 640),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      QuizProgress(
                          index: _currentQuestionIndex,
                          total: questions.length),
                      Expanded(
                        child: wide
                            ? _buildSideBySide(room.maxHeight)
                            : _buildUpright(room.maxHeight),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );

  /// Scrolls where it does not fit, each question from its top.
  Widget _buildScroll(List<Widget> children) => SingleChildScrollView(
        key: ValueKey(_currentQuestionIndex),
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );

  Widget _buildUpright(double height) {
    // On a low screen all the answers are in view if the picture stands next
    // to the question.
    final beside = height < 700;
    return _buildScroll([
      _buildQuestion(
        beside: beside,
        picture: (height * (beside ? .21 : .26)).clamp(96, 260),
      ),
      const SizedBox(height: 12),
      _buildAnswers(hint: true),
    ]);
  }

  Widget _buildSideBySide(double height) => Row(
        children: [
          Expanded(
            child: _buildScroll([
              _buildQuestion(
                  beside: false, picture: (height * .30).clamp(72, 260)),
              const SizedBox(height: 12),
              _buildAdPlace(),
            ]),
          ),
          const SizedBox(width: 16),
          Expanded(child: _buildScroll([_buildAnswers(hint: false)])),
        ],
      );

  Widget _buildQuestion({required bool beside, required double picture}) {
    final question = questions[_currentQuestionIndex];
    return QuestionSheet(
      question: question,
      beside: beside,
      pictureHeight: picture,
      onSpeak: () => _speak(question.question),
      onPlay: _playSound,
    );
  }

  /// Only before answering.
  bool get _hintOffered => !_isAnswered && !_hintUsed;

  /// The one place of the page that a reward for an ad comes from, below the
  /// question: the hint, and another chance after a wrong answer. It is kept
  /// free while there is neither. If the answers moved up instead, the next
  /// hint would come to lie where a child has just tapped one.
  Widget _buildAdPlace() => KeyedSubtree(
        key: _adPlace,
        child: _showExtraLifeOption
            ? _buildExtraLife()
            : Visibility(
                visible: _hintOffered,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: _buildHint(),
              ),
      );

  final GlobalKey _adPlace = GlobalKey();

  /// Another chance is offered for a few seconds only: on a low screen its
  /// place may have been scrolled away.
  void _showAdPlace() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final place = _adPlace.currentContext;
        if (place == null || !place.mounted) return;
        Scrollable.ensureVisible(
          place,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          duration: const Duration(milliseconds: 250),
        ).then((_) {
          if (!place.mounted) return null;
          return Scrollable.ensureVisible(
            place,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
            duration: const Duration(milliseconds: 250),
          );
        });
      });

  Widget _buildHint() => Center(
        child: RewardedAdButton(
          // A new one for each question: questions differ in height, and it
          // may come to lie under the finger that gave the last answer.
          key: ValueKey('hint $_currentQuestionIndex'),
          rewardDescription: 'watch_ad_hint'.tr(),
          placement: 'quiz_hint',
          onAdStarted: _onAdStarted,
          onAdFinished: _onAdFinished,
          onRewardEarned: (_) => _applyHint(),
        ),
      );

  Widget _buildExtraLife() => Center(
        child: RewardedAdButton(
          key: ValueKey('extra life $_currentQuestionIndex'),
          rewardDescription: 'watch_ad_extra_life'.tr(),
          placement: 'quiz_extra_life',
          onAdStarted: _onAdStarted,
          onAdFinished: _onAdFinished,
          onRewardEarned: (_) => _applyExtraLife(),
        ),
      );

  Widget _buildAnswers({required bool hint}) {
    final question = questions[_currentQuestionIndex];
    AnswerMark markOf(int index) {
      if (_eliminatedOptions.contains(index)) return AnswerMark.gone;
      if (!_isAnswered) return AnswerMark.none;
      if (index == question.correctOptionIndex) return AnswerMark.right;
      return selectedAnswer == question.options[index]
          ? AnswerMark.wrong
          : AnswerMark.none;
    }

    return Column(
      children: [
        if (hint) ...[_buildAdPlace(), const SizedBox(height: 14)],
        // The finger may still be tapping what was here before: the answer to
        // the last question, or "Play again".
        AfterRest(
          key: ObjectKey(question),
          child: Column(
            children: [
              for (final (i, option) in question.options.indexed)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : Touch.gap),
                  child: AnswerTile(
                    letter: String.fromCharCode(65 + i),
                    text: option,
                    mark: markOf(i),
                    onTap:
                        _isAnswered || _adRunning || _eliminatedOptions.contains(i)
                            ? null
                            : () => _checkAnswer(option),
                    onSpeak: () => _speak(option),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// An ad is opening: the quiz waits, silently, until [_onAdFinished].
  void _onAdStarted() {
    _advanceTimer?.cancel();
    _silence();
    setState(() => _adRunning = true);
  }

  /// The ad is gone, or there was none to show. An answered question moves on
  /// as usual, unless the reward has given it back to the child.
  void _onAdFinished() {
    if (!mounted) return;
    setState(() => _adRunning = false);
    if (_isAnswered) _advanceAfter(const Duration(seconds: 4));
  }

  void _applyHint() {
    if (!mounted || _isAnswered || _hintUsed) return;
    final question = questions[_currentQuestionIndex];
    final correctIndex = question.correctOptionIndex;
    final wrongIndices = <int>[];
    for (int i = 0; i < question.options.length; i++) {
      if (i != correctIndex) {
        wrongIndices.add(i);
      }
    }
    wrongIndices.shuffle();
    // Eliminate up to 2 wrong answers
    final toEliminate = wrongIndices.take(2).toSet();

    setState(() {
      _hintUsed = true;
      _hintUsedInQuiz = true;
      _eliminatedOptions = toEliminate;
    });

    showNote(context, 'hint_used'.tr(), icon: Icons.lightbulb_rounded);
  }

  void _applyExtraLife() {
    // Without the offer on screen the quiz has already moved on.
    if (!mounted || !_showExtraLifeOption) return;
    _advanceTimer?.cancel();
    setState(() {
      _extraLifeUsed = true;
      _showExtraLifeOption = false;
      _isAnswered = false;
      selectedAnswer = null;
      // Reset hint state for the retry
      _hintUsed = false;
      _eliminatedOptions = {};
    });

    showNote(context, 'extra_life_used'.tr(), icon: Icons.favorite_rounded);
  }

  /// Plays an animal sound in place of whatever is spoken or played now.
  Future<void> _playSound(String soundPath) async {
    _audioRequest++;
    _reader.stop();
    await _soundPlayer.play(soundPath);
  }

  void _checkAnswer(String answer) {
    // Who knows the answer need not hear the question to its end.
    _audioRequest++;
    _reader.stop();
    setState(() {
      _isAnswered = true;
      selectedAnswer = answer;
      questions[_currentQuestionIndex].userAnswer = answer;
    });

    final selectedIndex =
        questions[_currentQuestionIndex].options.indexOf(answer);
    final isCorrect =
        selectedIndex == questions[_currentQuestionIndex].correctOptionIndex;

    if (isCorrect) {
      _score++;
    }

    // Show extra life option on wrong answer (only once per quiz)
    if (!isCorrect && !_extraLifeUsed) {
      setState(() {
        _showExtraLifeOption = true;
      });
      _showAdPlace();

      // Auto-advance after delay if user doesn't use extra life
      _advanceAfter(const Duration(seconds: 4));
    } else {
      _advanceAfter(const Duration(seconds: 2));
    }
  }

  void _advanceAfter(Duration delay) {
    _advanceTimer?.cancel();
    _advanceTimer = Timer(delay, _advanceToNextQuestion);
  }

  void _advanceToNextQuestion() {
    _silence();

    if (_currentQuestionIndex < questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _isAnswered = false;
        selectedAnswer = null;
        _showExtraLifeOption = false;
        _hintUsed = false;
        _eliminatedOptions = {};
      });
      _present();
    } else {
      setState(() {
        _showExtraLifeOption = false;
      });
      _showResults();
    }
  }

  void _showResults() {
    final score = _score;
    final total = questions.length;
    final textsToRead = [
      'quiz_completed'.tr(),
      'result_correct_answers'
          .tr(namedArgs: {'count': '$score', 'total': '$total'}),
      'result_success_rate'
          .tr(namedArgs: {'percent': '${(score / total * 100).round()}'}),
      if (score / total >= greatRate) 'achievement_great_job'.tr(),
    ];

    // An ad that waits comes first, behind the card of a break; then the child
    // is where the button leads.
    void leave(BuildContext sheetContext, VoidCallback then) {
      _silence();
      _saveScore();
      Navigator.of(sheetContext).pop();
      breakThen(context, () => mounted ? then() : null);
    }

    void finish(BuildContext sheetContext) =>
        leave(sheetContext, () => Navigator.of(context).pop());
    void again(BuildContext sheetContext) => leave(sheetContext, _startAgain);

    _speakResultTexts(textsToRead);

    showQuizResults(
      context,
      score: score,
      total: total,
      onFinish: finish,
      onAgain: again,
      onAdStarted: _silence,
    );
  }

  void _startAgain() {
    if (!mounted) return;
    setState(() {
      _currentQuestionIndex = 0;
      _hintUsedInQuiz = false;
      _score = 0;
      _isAnswered = false;
      selectedAnswer = null;
      _hintUsed = false;
      _eliminatedOptions = {};
      _extraLifeUsed = false;
      _showExtraLifeOption = false;
      questions = QuizRepository.getQuestions(context);
      questions.shuffle();
      questions = questions.take(5).toList();
    });
    _present();
  }

  void _saveScore() {
    context.read<QuizProvider>().saveScore(QuizScore(
          correctAnswers: _score,
          totalQuestions: questions.length,
          usedHint: _hintUsedInQuiz,
          dateTime: DateTime.now(),
        ));
  }

  /// Reads [texts] one after another, until something else is spoken or
  /// played, or [_silence] is called.
  Future<void> _speakResultTexts(List<String> texts) async {
    final request = ++_audioRequest;
    for (var i = 0; i < texts.length; i++) {
      // The first text waits for the results to slide in.
      await Future.delayed(Duration(milliseconds: i == 0 ? 500 : 300));
      if (!mounted || request != _audioRequest) return;
      await _read(texts[i]);
    }
  }
}
