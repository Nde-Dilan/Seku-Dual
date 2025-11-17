import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/question.dart';

/// Service for OpenTDB API integration.
/// Fetches questions from the Open Trivia Database.
class OpenTDBService {
  static const String baseUrl = 'https://opentdb.com/api.php';

  /// Fetch questions from OpenTDB
  /// [amount]: Number of questions to fetch (default: 10)
  /// [category]: Optional category ID (see OpenTDB docs for IDs)
  /// [difficulty]: Optional difficulty (easy, medium, hard)
  /// [type]: Question type - 'boolean' for True/False, 'multiple' for Multiple Choice
  Future<List<Question>> fetchQuestions({
    int amount = 10,
    int? category,
    String? difficulty,
    String type = 'boolean',
  }) async {
    try {
      // Build URL with parameters
      final uri = Uri.parse(baseUrl).replace(queryParameters: {
        'amount': amount.toString(),
        'type': type,
        if (category != null) 'category': category.toString(),
        if (difficulty != null) 'difficulty': difficulty,
        'encode': 'url3986', // URL encoding for proper decoding
      });

      final response = await http.get(uri).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception(
              'Request timed out. Please check your internet connection.');
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Failed to fetch questions: HTTP ${response.statusCode}');
      }

      final jsonData = json.decode(response.body);

      if (jsonData['response_code'] != 0) {
        throw Exception(_getErrorMessage(jsonData['response_code']));
      }

      final results = jsonData['results'] as List<dynamic>;

      if (results.isEmpty) {
        throw Exception('No questions available for the selected criteria');
      }

      // Convert OpenTDB format to our Question format
      final questions = results.map((item) {
        // Decode URL-encoded strings
        final decodedItem = _decodeMap(item);
        return Question.fromOpenTDB(decodedItem);
      }).toList();

      return questions;
    } on http.ClientException {
      throw Exception('Network error. Please check your internet connection.');
    } catch (e) {
      if (e.toString().contains('Exception:')) {
        rethrow;
      }
      throw Exception('Failed to fetch questions: $e');
    }
  }

  /// Get available categories from OpenTDB
  Future<Map<int, String>> fetchCategories() async {
    try {
      const url = 'https://opentdb.com/api_category.php';
      final response = await http.get(Uri.parse(url)).timeout(
            const Duration(seconds: 10),
          );

      if (response.statusCode != 200) {
        throw Exception('Failed to fetch categories');
      }

      final jsonData = json.decode(response.body);
      final categories = <int, String>{};

      for (var category in jsonData['trivia_categories']) {
        categories[category['id']] = category['name'];
      }

      return categories;
    } catch (e) {
      throw Exception('Failed to fetch categories: $e');
    }
  }

  /// Decode URL-encoded map recursively
  Map<String, dynamic> _decodeMap(Map<String, dynamic> map) {
    final decoded = <String, dynamic>{};

    map.forEach((key, value) {
      if (value is String) {
        decoded[key] = Uri.decodeComponent(value);
      } else if (value is List) {
        decoded[key] = value.map((item) {
          if (item is String) {
            return Uri.decodeComponent(item);
          }
          return item;
        }).toList();
      } else {
        decoded[key] = value;
      }
    });

    return decoded;
  }

  /// Get error message from OpenTDB response code
  String _getErrorMessage(int code) {
    switch (code) {
      case 1:
        return 'No results found. Try different search criteria.';
      case 2:
        return 'Invalid parameter in request.';
      case 3:
        return 'Session token not found.';
      case 4:
        return 'Session token has returned all possible questions. Reset token.';
      default:
        return 'Unknown error occurred (code: $code)';
    }
  }

  /// Helper to get a user-friendly category name from OpenTDB category string
  String simplifyCategory(String category) {
    // Remove "Entertainment: " or "Science: " prefixes
    return category
        .replaceAll(
            RegExp(
                r'^(Entertainment|Science|Sports|Geography|History|Art|Celebrities|Animals|Vehicles|Comics|Gadgets|Anime|Cartoon):\s*'),
            '')
        .trim();
  }
}
