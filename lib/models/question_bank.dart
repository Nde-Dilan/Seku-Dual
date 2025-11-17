import 'question.dart';

/// Container for a collection of questions with metadata.
/// Represents a question bank file stored locally.
class QuestionBank {
  final String id; // filename or UUID
  final String title;
  final List<Question> questions;
  final DateTime createdAt;

  QuestionBank({
    required this.id,
    required this.title,
    required this.questions,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Get the number of questions in this bank
  int get questionCount => questions.length;

  /// Get unique categories from all questions
  Set<String> get categories {
    return questions.map((q) => q.category).where((c) => c.isNotEmpty).toSet();
  }

  /// Check if bank is empty
  bool get isEmpty => questions.isEmpty;

  /// Get a formatted display string for the bank
  String get displayInfo {
    return '$title ($questionCount questions)';
  }

  /// Create a QuestionBank with a generated ID from filename
  factory QuestionBank.fromFile({
    required String filename,
    required String title,
    required List<Question> questions,
    DateTime? createdAt,
  }) {
    return QuestionBank(
      id: filename,
      title: title,
      questions: questions,
      createdAt: createdAt,
    );
  }

  @override
  String toString() {
    return 'QuestionBank(id: $id, title: $title, questions: $questionCount)';
  }

  /// Create a copy with updated fields
  QuestionBank copyWith({
    String? id,
    String? title,
    List<Question>? questions,
    DateTime? createdAt,
  }) {
    return QuestionBank(
      id: id ?? this.id,
      title: title ?? this.title,
      questions: questions ?? this.questions,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
