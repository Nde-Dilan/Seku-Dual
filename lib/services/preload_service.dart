import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'storage_service.dart';

/// Service to load pre-loaded question packs on first app launch
class PreloadService {
  static const String _preloadedKey = 'preloaded_packs_loaded';

  /// Load pre-loaded question packs if not already loaded
  static Future<void> loadPreloadedPacks() async {
    final prefs = await SharedPreferences.getInstance();
    final alreadyLoaded = prefs.getBool(_preloadedKey) ?? false;

    if (alreadyLoaded) {
      return; // Already loaded, skip
    }

    try {
      final storageService = StorageService();

      // Load True/False pack
      final trueFalseContent =
          await rootBundle.loadString('assets/preloaded_truefalse.csv');
      await storageService.saveBank(
        'True_False_Pack.csv',
        trueFalseContent,
      );

      // Load Multiple Choice pack
      final mcqContent =
          await rootBundle.loadString('assets/preloaded_mcq.csv');
      await storageService.saveBank(
        'Multiple_Choice_Pack.csv',
        mcqContent,
      );

      // Mark as loaded
      await prefs.setBool(_preloadedKey, true);
    } catch (e) {
      // If preloading fails, don't mark as loaded so it can retry next time
      print('Failed to load preloaded packs: $e');
    }
  }

  /// Reset preloaded flag (useful for testing)
  static Future<void> resetPreloadFlag() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_preloadedKey);
  }
}
