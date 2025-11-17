/// Represents a single quiz question with its correct and incorrect answers.
///
/// Standard CSV format: question,correct,wrong1,wrong2,wrong3,category,difficulty
class Question {
  final String question;
  final String correct;
  final List<String> incorrect; // wrong1, wrong2, wrong3
  final String category;
  final String difficulty;

  Question({
    required this.question,
    required this.correct,
    required this.incorrect,
    required this.category,
    required this.difficulty,
  });

  /// Creates a Question from CSV row data
  /// Expects: [question, correct, wrong1, wrong2, wrong3, category, difficulty]
  factory Question.fromCsvRow(List<String> row) {
    if (row.length != 7) {
      throw FormatException(
          'Invalid CSV row: expected 7 columns, got ${row.length}');
    }

    return Question(
      question: row[0].trim(),
      correct: row[1].trim(),
      incorrect: [
        row[2].trim(),
        row[3].trim(),
        row[4].trim(),
      ],
      category: row[5].trim(),
      difficulty: row[6].trim(),
    );
  }

  /// Converts Question to CSV row format
  List<String> toCsvRow() {
    return [
      question,
      correct,
      ...incorrect,
      category,
      difficulty,
    ];
  }

  /// Creates a Question from OpenTDB API response format
  factory Question.fromOpenTDB(Map<String, dynamic> json) {
    // Get incorrect answers (OpenTDB boolean type only has 1)
    final incorrectList = (json['incorrect_answers'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    // Ensure we always have 3 incorrect answers (pad with empty strings or duplicates)
    while (incorrectList.length < 3) {
      if (incorrectList.isEmpty) {
        incorrectList.add('');
      } else {
        incorrectList
            .add(incorrectList[0]); // Duplicate the first incorrect answer
      }
    }

    return Question(
      question: json['question'] ?? '',
      correct: json['correct_answer'] ?? '',
      incorrect: incorrectList.take(3).toList(),
      category: json['category'] ?? 'General',
      difficulty: json['difficulty'] ?? 'medium',
    );
  }

  @override
  String toString() {
    return 'Question(question: $question, category: $category, difficulty: $difficulty)';
  }
}
