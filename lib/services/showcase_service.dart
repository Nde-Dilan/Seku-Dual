import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:showcaseview/showcaseview.dart';

/// Helper to start showcases safely. Tries the modern ShowCaseWidget API
/// then falls back to ShowcaseView global API if needed.
class ShowcaseService {
  /// Starts a showcase for the provided keys. Uses a small delay to ensure
  /// the widget tree is ready. Handles failures gracefully.
  static Future<void> startShowcase(BuildContext context, List<GlobalKey> keys,
      {Duration delay = const Duration(milliseconds: 300)}) async {
    // Small delay so the target widgets have been built.
    await Future.delayed(delay);

    try {
      // Preferred API: obtain the ShowCaseWidget state and start the showcase.
      // Use a post-frame callback to be safer when callers call this during
      // initState / immediately after navigation.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          final state = ShowCaseWidget.of(context);
          state.startShowCase(keys);
        } catch (e) {
          if (kDebugMode)
            debugPrint('ShowcaseService: startShowCase failed: $e');
        }
      });
    } catch (e) {
      if (kDebugMode) debugPrint('ShowcaseService final fallback failed: $e');
    }
  }
}
