import 'package:csv/csv.dart';
import '../models/question.dart';
import '../models/question_bank.dart';

/// Service for CSV parsing and generation.
/// Handles conversion between CSV format and Question objects.
class CsvService {
  static const String csvHeader =
      'question,correct,wrong1,wrong2,wrong3,category,difficulty';

  /// Parse CSV content into a list of Questions
  /// Validates structure and throws FormatException if invalid
  Future<List<Question>> parseCsv(String csvContent) async {
    try {
      // Remove BOM if present
      if (csvContent.startsWith('\uFEFF')) {
        csvContent = csvContent.substring(1);
      }

      final rows = const CsvToListConverter().convert(
        csvContent,
        eol: '\n',
        shouldParseNumbers: false,
      );

      if (rows.isEmpty) {
        throw const FormatException('CSV file is empty');
      }

      // Check if first row is header
      final firstRow =
          rows[0].map((e) => e.toString().toLowerCase().trim()).toList();
      final hasHeader = firstRow.join(',').contains('question') &&
          firstRow.join(',').contains('correct');

      final dataRows = hasHeader ? rows.skip(1) : rows;
      final questions = <Question>[];

      for (var i = 0; i < dataRows.length; i++) {
        final row = dataRows.elementAt(i);

        // Skip empty rows
        if (row.isEmpty ||
            row.every((cell) => cell.toString().trim().isEmpty)) {
          continue;
        }

        // Validate column count
        if (row.length != 7) {
          throw FormatException(
              'Invalid CSV structure at row ${i + (hasHeader ? 2 : 1)}: '
              'expected 7 columns, got ${row.length}');
        }

        try {
          final question =
              Question.fromCsvRow(row.map((e) => e.toString()).toList());
          questions.add(question);
        } catch (e) {
          throw FormatException(
              'Error parsing row ${i + (hasHeader ? 2 : 1)}: $e');
        }
      }

      if (questions.isEmpty) {
        throw const FormatException('No valid questions found in CSV');
      }

      return questions;
    } catch (e) {
      if (e is FormatException) {
        rethrow;
      }
      throw FormatException('Failed to parse CSV: $e');
    }
  }

  /// Generate CSV content from a list of Questions
  /// Includes header row
  String generateCsv(List<Question> questions) {
    if (questions.isEmpty) {
      throw ArgumentError('Cannot generate CSV from empty question list');
    }

    final rows = <List<String>>[
      // Header row
      [
        'question',
        'correct',
        'wrong1',
        'wrong2',
        'wrong3',
        'category',
        'difficulty'
      ],
      // Data rows
      ...questions.map((q) => q.toCsvRow()),
    ];

    return const ListToCsvConverter().convert(rows);
  }

  /// Parse CSV and create a QuestionBank
  Future<QuestionBank> parseCsvToBank({
    required String csvContent,
    required String filename,
    String? title,
  }) async {
    final questions = await parseCsv(csvContent);

    return QuestionBank.fromFile(
      filename: filename,
      title: title ?? filename.replaceAll('.csv', ''),
      questions: questions,
    );
  }

  /// Validate CSV structure without fully parsing
  /// Returns error message if invalid, null if valid
  Future<String?> validateCsvStructure(String csvContent) async {
    try {
      await parseCsv(csvContent);
      return null; // Valid
    } on FormatException catch (e) {
      return e.message;
    } catch (e) {
      return 'Unknown error: $e';
    }
  }

  /// Get a quick summary of CSV content
  Future<Map<String, dynamic>> getCsvSummary(String csvContent) async {
    try {
      final questions = await parseCsv(csvContent);
      final categories =
          questions.map((q) => q.category).where((c) => c.isNotEmpty).toSet();
      final difficulties =
          questions.map((q) => q.difficulty).where((d) => d.isNotEmpty).toSet();

      return {
        'questionCount': questions.length,
        'categories': categories.toList(),
        'difficulties': difficulties.toList(),
        'valid': true,
      };
    } catch (e) {
      return {
        'questionCount': 0,
        'error': e.toString(),
        'valid': false,
      };
    }
  }
}
