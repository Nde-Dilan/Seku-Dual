import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/question.dart';
import '../models/question_bank.dart';
import '../services/sound_service.dart';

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
  late List<String> _displayStatements; // True or False statements
  late List<bool> _correctAnswers; // Whether displayed statement is correct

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

  bool? _playerAAnswer;
  bool? _playerBAnswer;
  bool _playerAShowingResult = false;
  bool _playerBShowingResult = false;

  bool _playerAFinished = false;
  bool _playerBFinished = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _setupGame();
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

    // Generate display statements (50/50 correct or incorrect)
    _displayStatements = [];
    _correctAnswers = [];

    final random = Random();
    for (var question in _gameQuestions) {
      final showCorrect = random.nextBool();
      if (showCorrect) {
        _displayStatements.add(question.correct);
        _correctAnswers.add(true);
      } else {
        // Pick random incorrect answer
        final wrongAnswer =
            question.incorrect[random.nextInt(question.incorrect.length)];
        _displayStatements.add(wrongAnswer);
        _correctAnswers.add(false);
      }
    }
  }

  void _handlePlayerAAnswer(bool answer) {
    if (_playerAAnswer != null || _playerAShowingResult || _playerAFinished)
      return;
    setState(() => _playerAAnswer = answer);
    _checkPlayerAAnswer();
  }

  void _handlePlayerBAnswer(bool answer) {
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

    // Check if answer is correct
    final correctAnswer = _correctAnswers[_playerAQuestionIndex];
    if (_playerAAnswer == correctAnswer) {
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

    // Check if answer is correct
    final correctAnswer = _correctAnswers[_playerBQuestionIndex];
    if (_playerBAnswer == correctAnswer) {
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
      winnerText = '🏆 $_playerAName Wins!';
    } else if (_playerBScore > _playerAScore) {
      winnerText = '🏆 $_playerBName Wins!';
    } else {
      winnerText = '🤝 It\'s a Tie!';
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Game Over!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$_playerAName: $_playerAScore / ${_gameQuestions.length}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              '$_playerBName: $_playerBScore / ${_gameQuestions.length}',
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
            child: const Text('Back to Banks'),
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
            child: const Text('Play Again'),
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
    required int totalQuestions,
    required int score,
    required int streak,
    required bool? answer,
    required Function(bool) onAnswer,
    required bool showingResult,
    required bool finished,
    required Color color,
  }) {
    // Get current question data for this player
    final hasQuestion = questionIndex < _gameQuestions.length;
    final currentQuestion = hasQuestion ? _gameQuestions[questionIndex] : null;
    final correctAnswer = hasQuestion ? _correctAnswers[questionIndex] : false;
    final isCorrect = answer == correctAnswer;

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

                const SizedBox(height: 16),

                // Question text
                Expanded(
                  child: Center(
                    child: Text(
                      currentQuestion?.question ?? '',
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                      maxLines: 6,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),

                // Category chip
                if (currentQuestion != null &&
                    currentQuestion.category.isNotEmpty)
                  Chip(
                    label: Text(
                      currentQuestion.category,
                      style: const TextStyle(fontSize: 10),
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),

                // Result indicator
                if (showingResult) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: correctAnswer ? Colors.green : Colors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      correctAnswer ? '✓ TRUE' : '✗ FALSE',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Answer buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildAnswerButton(
                      icon: Icons.check,
                      isSelected: answer == true,
                      isCorrect: showingResult && answer == true && isCorrect,
                      isWrong: showingResult && answer == true && !isCorrect,
                      onTap: () => onAnswer(true),
                      color: Colors.green,
                      enabled: !showingResult,
                    ),
                    _buildAnswerButton(
                      icon: Icons.close,
                      isSelected: answer == false,
                      isCorrect: showingResult && answer == false && isCorrect,
                      isWrong: showingResult && answer == false && !isCorrect,
                      onTap: () => onAnswer(false),
                      color: Colors.red,
                      enabled: !showingResult,
                    ),
                  ],
                ),
              ],
            ),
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
