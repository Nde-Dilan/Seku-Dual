import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/easy_localization.dart';
import '../services/showcase_service.dart';
import '../models/question.dart';
import '../models/question_bank.dart';
import '../services/sound_service.dart';
import '../services/onboarding_service.dart';

class GamePage extends StatefulWidget {
  final QuestionBank questionBank;
  final int questionsPerGame;

  const GamePage({
    super.key,
    required this.questionBank,
    this.questionsPerGame = 10,
  });

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  late List<Question> _gameQuestions;
  late List<int>
      _playerAQuestionOrder; // Randomized question indices for Player A
  late List<int>
      _playerBQuestionOrder; // Randomized question indices for Player B
  bool _isMCQMode = false; // Detect if questions are MCQ type

  // Player names from settings
  String _playerAName = 'Player A';
  String _playerBName = 'Player B';

  // Independent progression for each player
  int _playerAQuestionIndex = 0;
  int _playerBQuestionIndex = 0;
  int _playerAScore = 0;
  int _playerBScore = 0;

  // Streak tracking
  int _playerAStreak = 0;
  int _playerBStreak = 0;

  String? _playerAAnswer; // Changed to String to support MCQ answers
  String? _playerBAnswer;
  bool _playerAShowingResult = false;
  bool _playerBShowingResult = false;

  bool _playerAFinished = false;
  bool _playerBFinished = false;

  // Showcase keys for game tutorial
  final GlobalKey _playerAControlsKey = GlobalKey();
  final GlobalKey _playerBControlsKey = GlobalKey();
  final GlobalKey _questionDisplayKey = GlobalKey();
  final GlobalKey _progressKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _setupGame();
    _checkAndShowGameOnboarding();
  }

  Future<void> _checkAndShowGameOnboarding() async {
    // Wait for UI to settle
    await Future.delayed(const Duration(milliseconds: 800));

    final hasSeenOnboarding = await OnboardingService.hasSeenGameOnboarding();
    final tutorialEnabled = await OnboardingService.isTutorialEnabled();

    if (!hasSeenOnboarding && tutorialEnabled && mounted) {
      _showGameWelcomeDialog();
    }
  }

  Future<void> _showGameWelcomeDialog() async {
    final startTour = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('game_tutorial_title'.tr()),
        content: Text('game_tutorial_message'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('skip'.tr()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('start_tour'.tr()),
          ),
        ],
      ),
    );

    await OnboardingService.setGameOnboardingSeen();

    if (startTour == true && mounted) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) {
        // Use ShowcaseService to start the tutorial; it will safely post-frame
        // and start the ShowCase sequence.
        await ShowcaseService.startShowcase(context, [
          _progressKey,
          _questionDisplayKey,
          _playerBControlsKey,
          _playerAControlsKey,
        ]);
      }
    }
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _playerAName = prefs.getString('playerAName') ?? 'Player A';
      _playerBName = prefs.getString('playerBName') ?? 'Player B';
    });
  }

  void _setupGame() {
    // Shuffle and take questions
    final allQuestions = List<Question>.from(widget.questionBank.questions);
    allQuestions.shuffle();

    final count = min(widget.questionsPerGame, allQuestions.length);
    _gameQuestions = allQuestions.take(count).toList();

    // Detect if MCQ mode (check if all incorrect answers are non-empty and different)
    _isMCQMode = _gameQuestions.isNotEmpty &&
        _gameQuestions.first.incorrect.every((ans) => ans.trim().isNotEmpty) &&
        _gameQuestions.first.incorrect.toSet().length >= 3;

    // Create randomized question order for each player (different order!)
    _playerAQuestionOrder = List.generate(count, (i) => i)..shuffle();
    _playerBQuestionOrder = List.generate(count, (i) => i)..shuffle();
  }

  void _handlePlayerAAnswer(String answer) {
    if (_playerAAnswer != null || _playerAShowingResult || _playerAFinished)
      return;
    setState(() => _playerAAnswer = answer);
    _checkPlayerAAnswer();
  }

  void _handlePlayerBAnswer(String answer) {
    if (_playerBAnswer != null || _playerBShowingResult || _playerBFinished)
      return;
    setState(() => _playerBAnswer = answer);
    _checkPlayerBAnswer();
  }

  Future<void> _triggerHapticFeedback(bool isCorrect) async {
    if (isCorrect) {
      SoundService.playCorrect();
    } else {
      SoundService.playIncorrect();
    }
  }

  void _checkPlayerAAnswer() {
    if (_playerAAnswer == null) return;

    setState(() => _playerAShowingResult = true);

    // Get the actual question for this player based on their randomized order
    final questionIdx = _playerAQuestionOrder[_playerAQuestionIndex];
    final question = _gameQuestions[questionIdx];

    // Check if answer is correct
    final isCorrect = _playerAAnswer == question.correct;
    if (isCorrect) {
      _playerAScore++;
      _playerAStreak++;
      _triggerHapticFeedback(true);
    } else {
      _playerAStreak = 0;
      _triggerHapticFeedback(false);
    }

    // Move to next question after delay
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;

      setState(() {
        _playerAQuestionIndex++;
        _playerAAnswer = null;
        _playerAShowingResult = false;

        // Check if player A finished
        if (_playerAQuestionIndex >= _gameQuestions.length) {
          _playerAFinished = true;
          _checkGameOver();
        }
      });
    });
  }

  void _checkPlayerBAnswer() {
    if (_playerBAnswer == null) return;

    setState(() => _playerBShowingResult = true);

    // Get the actual question for this player based on their randomized order
    final questionIdx = _playerBQuestionOrder[_playerBQuestionIndex];
    final question = _gameQuestions[questionIdx];

    // Check if answer is correct
    final isCorrect = _playerBAnswer == question.correct;
    if (isCorrect) {
      _playerBScore++;
      _playerBStreak++;
      _triggerHapticFeedback(true);
    } else {
      _playerBStreak = 0;
      _triggerHapticFeedback(false);
    }

    // Move to next question after delay
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;

      setState(() {
        _playerBQuestionIndex++;
        _playerBAnswer = null;
        _playerBShowingResult = false;

        // Check if player B finished
        if (_playerBQuestionIndex >= _gameQuestions.length) {
          _playerBFinished = true;
          _checkGameOver();
        }
      });
    });
  }

  void _checkGameOver() {
    // Game ends when first player finishes OR both finish
    if (_playerAFinished || _playerBFinished) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _showGameOver();
        }
      });
    }
  }

  void _showGameOver() {
    // Play game over sound
    SoundService.playGameOver();

    // Determine winner
    String winnerText;
    if (_playerAScore > _playerBScore) {
      winnerText = '🏆 ${'wins'.tr(namedArgs: {'player': _playerAName})}';
    } else if (_playerBScore > _playerAScore) {
      winnerText = '🏆 ${'wins'.tr(namedArgs: {'player': _playerBName})}';
    } else {
      winnerText = '🤝 ${'tie'.tr()}';
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('game_over'.tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'score_display'.tr(namedArgs: {
                'name': _playerAName,
                'score': _playerAScore.toString(),
                'total': _gameQuestions.length.toString(),
              }),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'score_display'.tr(namedArgs: {
                'name': _playerBName,
                'score': _playerBScore.toString(),
                'total': _gameQuestions.length.toString(),
              }),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Text(
              winnerText,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Return to banks page
            },
            child: Text('back_to_banks'.tr()),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              setState(() {
                _playerAQuestionIndex = 0;
                _playerBQuestionIndex = 0;
                _playerAScore = 0;
                _playerBScore = 0;
                _playerAAnswer = null;
                _playerBAnswer = null;
                _playerAShowingResult = false;
                _playerBShowingResult = false;
                _playerAFinished = false;
                _playerBFinished = false;
              });
              _setupGame();
            },
            child: Text('play_again'.tr()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalQuestions = _gameQuestions.length;

    // Calculate progress bar values
    final playerAProgress = _playerAScore / totalQuestions;
    final playerBProgress = _playerBScore / totalQuestions;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Player A (Top - Rotated 180°)
            Expanded(
              flex: 4,
              child: Transform.rotate(
                angle: pi,
                child: _buildPlayerSection(
                  playerName: _playerAName,
                  questionIndex: _playerAQuestionIndex,
                  questionOrder: _playerAQuestionOrder,
                  totalQuestions: totalQuestions,
                  score: _playerAScore,
                  streak: _playerAStreak,
                  answer: _playerAAnswer,
                  onAnswer: _handlePlayerAAnswer,
                  showingResult: _playerAShowingResult,
                  finished: _playerAFinished,
                  color: Colors.blue,
                ),
              ),
            ),

            // Center - Progress Bar
            Container(
              color: Theme.of(context).colorScheme.surface,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              child: _buildProgressBar(playerAProgress, playerBProgress),
            ),

            // Player B (Bottom - Normal orientation)
            Expanded(
              flex: 4,
              child: _buildPlayerSection(
                playerName: _playerBName,
                questionIndex: _playerBQuestionIndex,
                questionOrder: _playerBQuestionOrder,
                totalQuestions: totalQuestions,
                score: _playerBScore,
                streak: _playerBStreak,
                answer: _playerBAnswer,
                onAnswer: _handlePlayerBAnswer,
                showingResult: _playerBShowingResult,
                finished: _playerBFinished,
                color: Colors.purple,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar(double playerAProgress, double playerBProgress) {
    return Container(
      height: 8,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        color: Colors.grey[800],
      ),
      child: Row(
        children: [
          // Player A progress (from left)
          Expanded(
            flex: (playerAProgress * 100).round(),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(4),
                  bottomLeft: Radius.circular(4),
                ),
              ),
            ),
          ),
          // Empty space
          if (playerAProgress + playerBProgress < 1)
            Expanded(
              flex: ((1 - playerAProgress - playerBProgress) * 100).round(),
              child: Container(color: Colors.grey[800]),
            ),
          // Player B progress (from right)
          Expanded(
            flex: (playerBProgress * 100).round(),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.purple,
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(4),
                  bottomRight: Radius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerSection({
    required String playerName,
    required int questionIndex,
    required List<int> questionOrder,
    required int totalQuestions,
    required int score,
    required int streak,
    required String? answer,
    required Function(String) onAnswer,
    required bool showingResult,
    required bool finished,
    required Color color,
  }) {
    // Get current question data for this player based on their random order
    final hasQuestion = questionIndex < _gameQuestions.length;
    if (!hasQuestion) {
      return Container();
    }

    final questionIdx = questionOrder[questionIndex];
    final currentQuestion = _gameQuestions[questionIdx];
    final isCorrect = answer == currentQuestion.correct;

    return Container(
      color: finished ? Colors.grey[900] : color.withOpacity(0.1),
      padding: const EdgeInsets.all(12),
      child: finished
          ? _buildFinishedState(playerName, score, totalQuestions, color)
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Question counter and score
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Q ${questionIndex + 1}/$totalQuestions',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        if (streak >= 2) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.orange,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '🔥',
                                  style: TextStyle(fontSize: 12),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '$streak',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            playerName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$score',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                color: color,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Question text - larger for MCQ mode
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Text(
                        currentQuestion.question,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontSize: _isMCQMode ? 11 : 16,
                                ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),

                // Result indicator
                if (showingResult) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isCorrect ? Colors.green : Colors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isCorrect ? 'correct_answer'.tr() : 'wrong_answer'.tr(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // Answer buttons - different layouts for T/F vs MCQ
                if (_isMCQMode)
                  _buildMCQAnswers(currentQuestion, answer, showingResult,
                      isCorrect, onAnswer)
                else
                  _buildTrueFalseAnswers(
                      answer, showingResult, isCorrect, onAnswer),

                const SizedBox(height: 8),
              ],
            ),
    );
  }

  Widget _buildTrueFalseAnswers(
    String? answer,
    bool showingResult,
    bool isCorrect,
    Function(String) onAnswer,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildAnswerButton(
          icon: Icons.check,
          isSelected: answer == 'True',
          isCorrect: showingResult && answer == 'True' && isCorrect,
          isWrong: showingResult && answer == 'True' && !isCorrect,
          onTap: () => onAnswer('True'),
          color: Colors.green,
          enabled: !showingResult,
        ),
        _buildAnswerButton(
          icon: Icons.close,
          isSelected: answer == 'False',
          isCorrect: showingResult && answer == 'False' && isCorrect,
          isWrong: showingResult && answer == 'False' && !isCorrect,
          onTap: () => onAnswer('False'),
          color: Colors.red,
          enabled: !showingResult,
        ),
      ],
    );
  }

  Widget _buildMCQAnswers(
    Question question,
    String? answer,
    bool showingResult,
    bool isCorrect,
    Function(String) onAnswer,
  ) {
    // Get all options (correct + incorrect) and shuffle them
    final allOptions = [question.correct, ...question.incorrect]..shuffle();

    return Column(
      children: allOptions.map((option) {
        final isSelected = answer == option;
        final isThisCorrect = option == question.correct;

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: showingResult && isSelected
                ? (isCorrect ? Colors.green : Colors.red)
                : (showingResult && isThisCorrect
                    ? Colors.green.withOpacity(0.3)
                    : Colors.grey[800]),
            borderRadius: BorderRadius.circular(8),
            elevation: isSelected ? 4 : 1,
            child: InkWell(
              onTap: !showingResult ? () => onAnswer(option) : null,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Text(
                  option,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFinishedState(
      String playerName, int score, int totalQuestions, Color color) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, size: 64, color: color),
          const SizedBox(height: 16),
          Text(
            'Player $playerName',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Finished!',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Text(
            '$score / $totalQuestions',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnswerButton({
    required IconData icon,
    required bool isSelected,
    required bool isCorrect,
    required bool isWrong,
    required VoidCallback onTap,
    required Color color,
    required bool enabled,
  }) {
    Color buttonColor = color;
    if (isCorrect) {
      buttonColor = Colors.green;
    } else if (isWrong) {
      buttonColor = Colors.red;
    } else if (isSelected) {
      buttonColor = color.withOpacity(0.6);
    }

    return Material(
      color: buttonColor,
      borderRadius: BorderRadius.circular(50),
      elevation: isSelected || isCorrect || isWrong ? 8 : 2,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(50),
        child: Container(
          width: 80,
          height: 80,
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 48,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
