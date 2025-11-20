import 'package:shared_preferences/shared_preferences.dart';

/// Service to manage onboarding and tutorial state
class OnboardingService {
  static const String _homeOnboardingKey = 'has_seen_home_onboarding';
  static const String _gameOnboardingKey = 'has_seen_game_onboarding';
  static const String _tutorialEnabledKey = 'tutorial_enabled';

  /// Check if user has seen the home onboarding
  static Future<bool> hasSeenHomeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_homeOnboardingKey) ?? false;
  }

  /// Mark home onboarding as seen
  static Future<void> setHomeOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_homeOnboardingKey, true);
  }

  /// Check if user has seen the game onboarding
  static Future<bool> hasSeenGameOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_gameOnboardingKey) ?? false;
  }

  /// Mark game onboarding as seen
  static Future<void> setGameOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_gameOnboardingKey, true);
  }

  /// Check if tutorial is enabled
  static Future<bool> isTutorialEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_tutorialEnabledKey) ?? true; // Default to enabled
  }

  /// Set tutorial enabled state
  static Future<void> setTutorialEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_tutorialEnabledKey, enabled);
  }

  /// Reset all onboarding (for testing or when user wants to see it again)
  static Future<void> resetOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_homeOnboardingKey);
    await prefs.remove(_gameOnboardingKey);
  }
}
