import 'package:vibration/vibration.dart';

/// Service for playing haptic feedback during gameplay.
/// Uses vibration patterns to provide audio-like feedback.
class SoundService {
  static bool _soundEnabled = true;

  /// Enable or disable sound effects
  static void setSoundEnabled(bool enabled) {
    _soundEnabled = enabled;
  }

  /// Play correct answer feedback (short happy vibration)
  static Future<void> playCorrect() async {
    if (!_soundEnabled) return;

    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        // Quick double tap pattern for correct
        await Vibration.vibrate(duration: 50);
        await Future.delayed(const Duration(milliseconds: 50));
        await Vibration.vibrate(duration: 50);
      }
    } catch (e) {
      // Silently fail if vibration not available
    }
  }

  /// Play incorrect answer feedback (longer single vibration)
  static Future<void> playIncorrect() async {
    if (!_soundEnabled) return;

    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        // Single longer vibration for incorrect
        await Vibration.vibrate(duration: 200);
      }
    } catch (e) {
      // Silently fail
    }
  }

  /// Play game over feedback (celebration pattern)
  static Future<void> playGameOver() async {
    if (!_soundEnabled) return;

    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        // Triple tap pattern for game over
        await Vibration.vibrate(duration: 100);
        await Future.delayed(const Duration(milliseconds: 100));
        await Vibration.vibrate(duration: 100);
        await Future.delayed(const Duration(milliseconds: 100));
        await Vibration.vibrate(duration: 100);
      }
    } catch (e) {
      // Silently fail
    }
  }
}
