import 'package:flutter/services.dart';
import '../models/app_usage_model.dart';

/// Service for reading app usage statistics via Android UsageStatsManager.
class UsageStatsService {
  UsageStatsService._();

  static const MethodChannel _channel = MethodChannel('com.focusframe/usage');
  static bool _hasPermission = false;
  static bool get hasPermission => _hasPermission;

  /// System apps that usually shouldn't be counted for distraction stats
  static const _ignoredPackages = [
    'com.android.systemui',
    'com.android.launcher',
    'com.google.android.apps.nexuslauncher',
    'com.sec.android.app.launcher',
    'com.miui.home',
    'com. focusframe.focus_frame_new',
  ];

  static Future<bool> checkPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('checkPermission');
      _hasPermission = result ?? false;
      return _hasPermission;
    } on PlatformException {
      return false;
    }
  }

  static Future<List<AppUsageRecord>> getTodayUsage() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    return getUsageForDateRange(startOfDay, now);
  }

  static Future<List<AppUsageRecord>> getUsageForDateRange(
    DateTime start,
    DateTime end,
  ) async {
    if (!_hasPermission) {
      await checkPermission();
      if (!_hasPermission) return [];
    }

    try {
      final List<dynamic> result = await _channel.invokeMethod('getUsage', {
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
      });

      final List<AppUsageRecord> records = [];

      for (var item in result) {
        if (item is Map) {
          final packageName = item['packageName'] as String;
          final appName = item['appName'] as String? ?? packageName;
          final totalTimeMs = item['totalTimeInForeground'] as int;
          final launches = item['launches'] as int? ?? 0;
          
          // Skip system apps or usage < 1 minute (60,000 ms) for cleaner UI
          if (_ignoredPackages.contains(packageName) || totalTimeMs < 60000) {
            continue;
          }

          records.add(
            AppUsageRecord(
              packageName: packageName,
              appName: appName,
              usageSeconds: totalTimeMs ~/ 1000,
              launches: launches,
              date: start,
            ),
          );
        }
      }

      // Sort descending by usage
      records.sort((a, b) => b.usageSeconds.compareTo(a.usageSeconds));
      return records;

    } on PlatformException {
      return []; // Return empty on errors or lack of permission
    }
  }
}
