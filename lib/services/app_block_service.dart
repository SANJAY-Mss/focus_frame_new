import 'package:flutter/services.dart';

class AppBlockService {
  AppBlockService._();

  static const MethodChannel _channel = MethodChannel('com.focusframe/usage');

  static Future<void> openUsageAccessSettings() async {
    try {
      await _channel.invokeMethod('openUsageSettings');
    } catch (_) {}
  }

  static Future<void> openAccessibilitySettings() async {
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } catch (_) {}
  }

  static Future<bool> checkOverlayPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('checkOverlayPermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openOverlaySettings() async {
    try {
      await _channel.invokeMethod('openOverlaySettings');
    } catch (_) {}
  }

  static Future<void> bringToForeground() async {
    try {
      await _channel.invokeMethod('bringToForeground');
    } catch (_) {}
  }

  /// Reads the pending intervention request written by the native AccessibilityService.
  /// Returns a map with 'app' (package name) and 'minutes' (usage), or null if none.
  static Future<Map<String, dynamic>?> getPendingIntervention() async {
    try {
      final result = await _channel.invokeMethod('getPendingIntervention');
      if (result == null) return null;
      return Map<String, dynamic>.from(result as Map);
    } catch (_) {
      return null;
    }
  }

  /// Clears the pending intervention so it doesn't re-trigger on next resume.
  static Future<void> clearPendingIntervention() async {
    try {
      await _channel.invokeMethod('clearPendingIntervention');
    } catch (_) {}
  }

  /// Starts the native foreground service that tracks the target app every second.
  /// Returns true if the service was started successfully.
  static Future<bool> startLiveTracking({
    required String packageName,
    required int limitSeconds,
  }) async {
    try {
      await _channel.invokeMethod('startLiveTracking', {
        'packageName': packageName,
        'limitSeconds': limitSeconds,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Stops the live tracking foreground service.
  static Future<void> stopLiveTracking() async {
    try {
      await _channel.invokeMethod('stopLiveTracking');
    } catch (_) {}
  }

  /// Starts the always-on Guardian background service that enforces all daily app limits.
  static Future<void> startGuardianMode() async {
    try {
      await _channel.invokeMethod('startLiveTracking', {
        'packageName': 'guardian',
        'limitSeconds': 86400, // 24 hours — it self-manages via SharedPrefs
      });
    } catch (_) {}
  }

  /// Checks if an app is in the block list and its time is exceeded.
  static bool shouldBlockApp({
    required String packageName,
    required int usageSeconds,
    required int limitMinutes,
  }) {
    return usageSeconds >= limitMinutes * 60;
  }
}
