import 'dart:async';
import 'package:animal_sounds_flutter/models/quiz_question.dart';
import 'package:animal_sounds_flutter/models/quiz_score.dart';
import 'package:animal_sounds_flutter/providers/quiz_provider.dart';
import 'package:animal_sounds_flutter/repositories/quiz_repository.dart';
import 'package:animal_sounds_flutter/services/ad_breaks.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/sound_player.dart';
import 'package:animal_sounds_flutter/services/sound_stopper.dart';
import 'package:animal_sounds_flutter/utils/colors/colors.dart';
import 'package:animal_sounds_flutter/utils/status_bar.dart';
import 'package:animal_sounds_flutter/widgets/rewarded_ad_button.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';

class QuizPage extends StatefulWidget {
  const QuizPage({Key? key}) : super(key: key);

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> with TickerProviderStateMixin {
  int _currentQuestionIndex = 0;
  int _score = 0;
  bool _isAnswered = false;
  late List<QuizQuestion> questions;
  String? selectedAnswer;
  final SoundPlayer _soundPlayer = SoundPlayer();
  final FlutterTts flutterTts = FlutterTts();
  bool _isTtsInitialized = false;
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

  late AnimationController _soundBtnController;
  late Animation<double> _soundBtnAnimation;

  Future<void> _initTts() async {
    await flutterTts.setLanguage(context.locale.languageCode);
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setVolume(1.0);
    await flutterTts.setPitch(1.0);
  }

  /// Speaks [text] in place of whatever is spoken or played now.
  Future<void> _speak(String text) async {
    final request = ++_audioRequest;
    await _soundPlayer.stop();
    await flutterTts.stop();
    if (request == _audioRequest) await flutterTts.speak(text);
  }

  /// Stops speech and sound, also those about to start.
  void _silence() {
    _audioRequest++;
    _soundPlayer.stop();
    flutterTts.stop();
  }

  @override
  void initState() {
    super.initState();
    _soundBtnController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _soundBtnAnimation = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _soundBtnController, curve: Curves.easeInOut),
    );

    SoundStopper.add(_silence);

    // Pre-load rewarded ad
    _adService.loadRewardedAd();
  }

  @override
  void dispose() {
    _soundBtnController.dispose();
    _advanceTimer?.cancel();
    SoundStopper.remove(_silence);
    _silence();
    _soundPlayer.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_isTtsInitialized) {
      _initTts();
      _isTtsInitialized = true;
    }

    questions = QuizRepository.getQuestions(context);
    questions.shuffle();
    questions = questions.take(5).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(
          'quiz'.tr(),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        ),
        backgroundColor: Colors.transparent,
        systemOverlayStyle: darkStatusBar,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                size: 18, color: AppColors.onSurface),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          _buildScoreBadge(),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            children: [
              const SizedBox(height: 8),
              _buildProgressBar(),
              const SizedBox(height: 20),
              // Scrolls as a whole: in landscape the card alone fills the
              // screen.
              Expanded(
                child: SingleChildScrollView(
                  key: ValueKey(_currentQuestionIndex),
                  child: Column(
                    children: [
                      _buildQuestionCard(),
                      const SizedBox(height: 10),
                      // Hint button row (only before answering)
                      if (!_isAnswered && !_hintUsed)
                        _buildHintRow(),
                      const SizedBox(height: 6),
                      _buildAnswerOptions(),
                    ],
                  ),
                ),
              ),
              // Extra life option (after wrong answer)
              if (_showExtraLifeOption) _buildExtraLifeRow(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHintRow() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: RewardedAdButton(
        rewardDescription: 'watch_ad_hint'.tr(),
        placement: 'quiz_hint',
        gradientColors: const [Color(0xFF42A5F5), Color(0xFF1565C0)],
        icon: Icons.lightbulb_rounded,
        onAdStarted: _onAdStarted,
        onAdFinished: _onAdFinished,
        onRewardEarned: (amount) {
          _applyHint();
        },
      ),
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

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.lightbulb_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              'hint_used'.tr(),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        backgroundColor: AppColors.info,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildExtraLifeRow() {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: RewardedAdButton(
        rewardDescription: 'watch_ad_extra_life'.tr(),
        placement: 'quiz_extra_life',
        gradientColors: const [Color(0xFFEF5350), Color(0xFFC62828)],
        icon: Icons.favorite_rounded,
        onAdStarted: _onAdStarted,
        onAdFinished: _onAdFinished,
        onRewardEarned: (amount) {
          _applyExtraLife();
        },
      ),
    );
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

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.favorite_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              'extra_life_used'.tr(),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildScoreBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF176), Color(0xFFFFD54F)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.withOpacity(0.25),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Color(0xFFF57F17), size: 20),
          const SizedBox(width: 4),
          Text(
            '$_score',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFFF57F17),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    final progress = (_currentQuestionIndex + 1) / questions.length;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'quiz_progress.question_progress'.tr(namedArgs: {
                'current': '${_currentQuestionIndex + 1}',
                'total': '${questions.length}'
              }),
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'quiz_progress.completion'.tr(namedArgs: {
                'percent':
                    '${((_currentQuestionIndex) / questions.length * 100).toInt()}'
              }),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          key: const ValueKey('quiz track'),
          height: 10,
          width: double.infinity,
          alignment: AlignmentDirectional.centerStart,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(5),
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: progress),
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
            builder: (context, value, child) {
              return FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: value,
                child: Container(
                  key: const ValueKey('quiz filled'),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primaryLight,
                        AppColors.primary,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionCard() {
    final question = questions[_currentQuestionIndex];
    final isSoundQuestion =
        question.question.contains("quiz_questions.which_animal_sound".tr());

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          if (!isSoundQuestion && question.imagePath != null)
            Container(
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: AppColors.surfaceContainerLow,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  question.imagePath!,
                  fit: BoxFit.contain,
                ),
              ),
            )
          else if (isSoundQuestion && question.soundPath != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: ScaleTransition(
                scale: _soundBtnAnimation,
                child: GestureDetector(
                  onTap: () => _playSound(question.soundPath!),
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF81D4FA), Color(0xFF039BE5)],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.tertiary.withOpacity(0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.graphic_eq_rounded,
                      size: 42,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  question.question,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                    height: 1.3,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 6),
              _buildSmallTtsButton(() => _speak(question.question)),
            ],
          ),
        ],
      ),
    );
  }

  /// Plays an animal sound in place of whatever is spoken or played now.
  Future<void> _playSound(String soundPath) async {
    final request = ++_audioRequest;
    await flutterTts.stop();
    if (request == _audioRequest) await _soundPlayer.play(soundPath);
  }

  Widget _buildAnswerOptions() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: questions[_currentQuestionIndex].options.length,
        itemBuilder: (context, index) {
          // If this option was eliminated by hint, show it disabled/hidden
          if (_eliminatedOptions.contains(index)) {
            return _buildEliminatedOption(index);
          }

          final option = questions[_currentQuestionIndex].options[index];
          final isCorrectOption =
              index == questions[_currentQuestionIndex].correctOptionIndex;
          final isSelectedOption = selectedAnswer == option;

          Color bgColor = AppColors.surfaceContainerLow;
          Color borderColor = AppColors.outlineVariant.withOpacity(0.3);
          Color textColor = AppColors.onSurface;
          IconData? trailingIcon;
          Color? trailingIconColor;

          if (_isAnswered) {
            if (isCorrectOption) {
              bgColor = const Color(0xFFE8F5E9);
              borderColor = AppColors.success;
              textColor = const Color(0xFF2E7D32);
              trailingIcon = Icons.check_circle_rounded;
              trailingIconColor = AppColors.success;
            } else if (isSelectedOption) {
              bgColor = const Color(0xFFFFEBEE);
              borderColor = AppColors.error;
              textColor = const Color(0xFFC62828);
              trailingIcon = Icons.cancel_rounded;
              trailingIconColor = AppColors.error;
            }
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor, width: 1.5),
                boxShadow: [
                  if (!_isAnswered)
                    BoxShadow(
                      color: Colors.black.withOpacity(0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _isAnswered || _adRunning
                      ? null
                      : () => _checkAnswer(option),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 16),
                    child: Row(
                      children: [
                        // Option letter badge
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: _isAnswered && isCorrectOption
                                ? AppColors.success
                                : _isAnswered && isSelectedOption
                                    ? AppColors.error
                                    : AppColors.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              String.fromCharCode(65 + index),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: _isAnswered &&
                                        (isCorrectOption || isSelectedOption)
                                    ? Colors.white
                                    : AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            option,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                          ),
                        ),
                        _buildSmallTtsButton(() => _speak(option)),
                        if (_isAnswered && trailingIcon != null) ...[
                          const SizedBox(width: 6),
                          Icon(trailingIcon,
                              color: trailingIconColor, size: 24),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Builds a faded/crossed-out option for eliminated answers.
  Widget _buildEliminatedOption(int index) {
    final option = questions[_currentQuestionIndex].options[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerHigh.withOpacity(0.4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.outlineVariant.withOpacity(0.2),
            width: 1.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    String.fromCharCode(65 + index),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppColors.onSurfaceVariant.withOpacity(0.3),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  option,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant.withOpacity(0.3),
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ),
              Icon(
                Icons.close_rounded,
                color: AppColors.error.withOpacity(0.4),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _checkAnswer(String answer) {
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
    // Rate and stars always follow the real score, also after doubling.
    final successRate = score / total;
    final successPercent = (successRate * 100).toStringAsFixed(0);
    final rateText =
        'quiz_result.success_rate'.tr(namedArgs: {'percent': successPercent});
    final isGreat = successRate >= 0.7;

    final textsToRead = [
      'quiz_completed'.tr(),
      'result_correct_answers'.tr(namedArgs: {
        'count': '$score',
        'total': '$total'
      }),
      'result_success_rate'.tr(namedArgs: {'percent': successPercent}),
    ];

    /// Only the number shown is doubled, never the score that is saved.
    bool scoreDoubled = false;

    void finish(BuildContext sheetContext) {
      _silence();
      _saveScore();
      Navigator.of(sheetContext).pop();
      final breaks = context.read<AdBreaks>();
      Navigator.of(context).pop();
      breaks.take();
    }

    /// The next quiz waits for the ad that may come here.
    void again(BuildContext sheetContext) {
      _silence();
      _saveScore();
      Navigator.of(sheetContext).pop();
      context.read<AdBreaks>().take(then: _startAgain);
    }

    _speakResultTexts(textsToRead);

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return _ResultsSheet(
              onBack: () => finish(sheetContext),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle bar
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Title
                  Text(
                    'quiz_result.completed'.tr(),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Circular progress
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 120,
                          height: 120,
                          child: CircularProgressIndicator(
                            value: successRate,
                            strokeWidth: 10,
                            backgroundColor: AppColors.surfaceContainerHigh,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isGreat
                                  ? AppColors.success
                                  : AppColors.secondary,
                            ),
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              scoreDoubled ? '${score * 2}' : '$score/$total',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: AppColors.onSurface,
                              ),
                            ),
                            Text(
                              // "%40" or "40%", as the line below has it.
                              rateText.split(':').last.trim(),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Stars row
                  if (isGreat)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        3,
                        (i) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            i < (successRate * 3).ceil()
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: const Color(0xFFFFC107),
                            size: 36,
                          ),
                        ),
                      ),
                    ),
                  if (isGreat) const SizedBox(height: 8),
                  Text(
                    rateText,
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Double Score rewarded ad button
                  if (!scoreDoubled)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: RewardedAdButton(
                        rewardDescription: 'watch_ad_double_score'.tr(),
                        placement: 'quiz_double_score',
                        gradientColors: const [
                          Color(0xFFFFC107),
                          Color(0xFFFF8F00),
                        ],
                        icon: Icons.star_rounded,
                        onAdStarted: _silence,
                        onRewardEarned: (amount) {
                          if (!sheetContext.mounted) return;
                          setSheetState(() {
                            scoreDoubled = true;
                          });
                        },
                      ),
                    ),
                  if (scoreDoubled)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8E1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFFFC107).withOpacity(0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_circle_rounded,
                                color: Color(0xFFF57F17), size: 20),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'score_doubled'.tr(),
                                style: const TextStyle(
                                  color: Color(0xFFF57F17),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  // Action buttons
                  Row(
                    children: [
                      // Go Home
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => finish(sheetContext),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(
                                color: AppColors.outlineVariant, width: 1.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            'finish'.tr(),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Try Again
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF66BB6A), Color(0xFF43A047)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: () => again(sheetContext),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              'play_again'.tr(),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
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
      if (request != _audioRequest) return;

      final spoken = Completer<void>();
      // Also called for later texts, as the handler stays in place.
      flutterTts.setCompletionHandler(() {
        if (!spoken.isCompleted) spoken.complete();
      });
      await flutterTts.speak(texts[i]);
      await spoken.future;
    }
  }

  Widget _buildSmallTtsButton(VoidCallback onPressed) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: AppColors.primaryContainer.withOpacity(0.5),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.volume_up_rounded,
          size: 15,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }
}

/// The white sheet with the results of a quiz. Scrolls where it does not fit,
/// such as in landscape.
class _ResultsSheet extends StatelessWidget {
  const _ResultsSheet({required this.onBack, required this.child});

  /// The system back button, which would otherwise leave the child on a quiz
  /// that is over, with the score lost.
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              28, 28, 28, 36 + MediaQuery.paddingOf(context).bottom),
          child: child,
        ),
      ),
    );
  }
}
