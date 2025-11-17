import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// Service for local file I/O operations.
/// All file operations go through this service for consistency.
class StorageService {
  static const String _questionBanksDir = 'question_banks';

  /// Get the app's documents directory
  Future<Directory> getAppDocumentsDirectory() async {
    return await getApplicationDocumentsDirectory();
  }

  /// Get the question banks directory, creating it if it doesn't exist
  Future<Directory> getQuestionBanksDirectory() async {
    final appDir = await getAppDocumentsDirectory();
    final banksDir = Directory('${appDir.path}/$_questionBanksDir');

    if (!await banksDir.exists()) {
      await banksDir.create(recursive: true);
    }

    return banksDir;
  }

  /// Save a question bank CSV file
  /// Returns the absolute path of the saved file
  Future<String> saveBank(String filename, String csvContent) async {
    try {
      final banksDir = await getQuestionBanksDirectory();

      // Ensure filename ends with .csv
      if (!filename.endsWith('.csv')) {
        filename = '$filename.csv';
      }

      final file = File('${banksDir.path}/$filename');
      await file.writeAsString(csvContent);

      return file.path;
    } catch (e) {
      throw Exception('Failed to save question bank: $e');
    }
  }

  /// Load a question bank CSV file by filename
  Future<String> loadBank(String filename) async {
    try {
      final banksDir = await getQuestionBanksDirectory();
      final file = File('${banksDir.path}/$filename');

      if (!await file.exists()) {
        throw Exception('Question bank file not found: $filename');
      }

      return await file.readAsString();
    } catch (e) {
      throw Exception('Failed to load question bank: $e');
    }
  }

  /// List all question bank files
  Future<List<FileSystemEntity>> listBankFiles() async {
    try {
      final banksDir = await getQuestionBanksDirectory();
      final files = banksDir
          .listSync()
          .where((entity) => entity is File && entity.path.endsWith('.csv'))
          .toList();

      // Sort by modification date (newest first)
      files.sort((a, b) {
        final aStat = (a as File).statSync();
        final bStat = (b as File).statSync();
        return bStat.modified.compareTo(aStat.modified);
      });

      return files;
    } catch (e) {
      throw Exception('Failed to list question banks: $e');
    }
  }

  /// Delete a question bank file
  Future<void> deleteBank(String filename) async {
    try {
      final banksDir = await getQuestionBanksDirectory();
      final file = File('${banksDir.path}/$filename');

      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      throw Exception('Failed to delete question bank: $e');
    }
  }

  /// Get file info (name without extension, size, modified date)
  Future<Map<String, dynamic>> getFileInfo(String filePath) async {
    try {
      final file = File(filePath);
      final stat = await file.stat();
      final filename = file.uri.pathSegments.last;
      final nameWithoutExtension = filename.replaceAll('.csv', '');

      return {
        'filename': filename,
        'title': nameWithoutExtension,
        'size': stat.size,
        'modified': stat.modified,
        'path': filePath,
      };
    } catch (e) {
      throw Exception('Failed to get file info: $e');
    }
  }

  /// Check if a bank file exists
  Future<bool> bankExists(String filename) async {
    try {
      final banksDir = await getQuestionBanksDirectory();
      final file = File('${banksDir.path}/$filename');
      return await file.exists();
    } catch (e) {
      return false;
    }
  }

  /// Generate a unique filename with timestamp
  /// Format: {title}_{timestamp}.csv
  String generateFilename(String title) {
    final now = DateTime.now();
    final formattedDate = '${[
      now.year.toString().padLeft(4, '0'),
      now.month.toString().padLeft(2, '0'),
      now.day.toString().padLeft(2, '0')
    ].join('-')}_${[
      now.hour.toString().padLeft(2, '0'),
      now.minute.toString().padLeft(2, '0'),
      now.second.toString().padLeft(2, '0')
    ].join('-')}';

    final sanitizedTitle = (title.isEmpty ? 'bank' : title)
        .replaceAll(RegExp(r'[^\w\s-]'), '') // Remove special chars
        .replaceAll(RegExp(r'\s+'), '_') // Replace spaces with underscores
        .toLowerCase();

    return '${sanitizedTitle}_$formattedDate.csv';
  }

  /// Clear all question banks (use with caution!)
  Future<void> clearAllBanks() async {
    try {
      final files = await listBankFiles();

      for (var file in files) {
        await file.delete();
      }
    } catch (e) {
      throw Exception('Failed to clear all banks: $e');
    }
  }
}

