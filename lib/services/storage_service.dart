import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/session_model.dart';
import '../models/app_usage_model.dart';
import '../models/blocked_app_model.dart';
import '../core/constants.dart';

class StorageService {
  static late Box<Session> _sessionsBox;
  static late Box<BlockedApp> _blockedAppsBox;
  static late Box<AppUsageRecord> _usageBox;
  static late Box<dynamic> _settingsBox;
  static late SharedPreferences _sharedPrefs;

  static Future<void> init() async {
    _sharedPrefs = await SharedPreferences.getInstance();
    await Hive.initFlutter();

    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(SessionAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(AppUsageAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(BlockedAppAdapter());
    }

    _sessionsBox = await Hive.openBox<Session>(AppConstants.sessionsBox);
    _blockedAppsBox = await Hive.openBox<BlockedApp>(AppConstants.blockedAppsBox);
    _usageBox = await Hive.openBox<AppUsageRecord>(AppConstants.usageBox);
    _settingsBox = await Hive.openBox<dynamic>(AppConstants.settingsBox);
  }

  // ---- Sessions ----
  static Future<void> saveSession(Session session) async {
    await _sessionsBox.put(session.id, session);
  }

  static List<Session> getAllSessions() {
    final sessions = _sessionsBox.values.toList();
    sessions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return sessions;
  }

  static List<Session> getSessionsForDate(DateTime date) {
    return _sessionsBox.values.where((s) {
      return s.timestamp.year == date.year &&
          s.timestamp.month == date.month &&
          s.timestamp.day == date.day;
    }).toList();
  }

  static int getTodayFocusSeconds() {
    final today = DateTime.now();
    return getSessionsForDate(today)
        .where((s) => s.isCompleted)
        .fold<int>(0, (sum, s) => sum + s.actualDurationSeconds);
  }

  static int getWeeklyFocusSeconds() {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    return _sessionsBox.values
        .where((s) =>
            s.isCompleted &&
            s.timestamp.isAfter(weekStart.subtract(const Duration(days: 1))))
        .fold<int>(0, (sum, s) => sum + s.actualDurationSeconds);
  }

  // ---- Blocked Apps ----
  static Future<void> saveBlockedApp(BlockedApp app) async {
    await _blockedAppsBox.put(app.packageName, app);
  }

  static Future<void> deleteBlockedApp(String packageName) async {
    await _blockedAppsBox.delete(packageName);
  }

  static List<BlockedApp> getAllBlockedApps() {
    return _blockedAppsBox.values.toList();
  }

  static BlockedApp? getBlockedApp(String packageName) {
    return _blockedAppsBox.get(packageName);
  }

  // ---- Usage Records ----
  static Future<void> saveUsageRecords(List<AppUsageRecord> records) async {
    await _usageBox.clear();
    for (final r in records) {
      await _usageBox.put(r.packageName, r);
    }
  }

  static List<AppUsageRecord> getTodayUsageRecords() {
    return _usageBox.values.toList()
      ..sort((a, b) => b.usageSeconds.compareTo(a.usageSeconds));
  }

  // ---- Settings ----
  static T? getSetting<T>(String key) => _settingsBox.get(key) as T?;

  static Future<void> saveSetting<T>(String key, T value) async {
    await _settingsBox.put(key, value);
  }

  static bool isOnboardingDone() {
    return _settingsBox.get(AppConstants.keyOnboardingDone, defaultValue: false) as bool;
  }

  static Future<void> setOnboardingDone() async {
    await _settingsBox.put(AppConstants.keyOnboardingDone, true);
  }

  static Future<void> clearAllData() async {
    await _sessionsBox.clear();
    await _usageBox.clear();
    await _settingsBox.clear();
    // Keep blocked apps
  }

  // ---- Native Synchronization Layer ----
  // IMPORTANT: Flutter's shared_preferences package AUTOMATICALLY adds 'flutter.' prefix.
  // So writing 'isAggressiveMode' here → native reads 'flutter.isAggressiveMode'. Do NOT add the prefix manually.

  static Future<void> syncIsAggressiveMode(bool isAggressive) async {
    await _sharedPrefs.setBool('isAggressiveMode', isAggressive);
  }

  static Future<void> enableGuardianMode() async {
    await _sharedPrefs.setBool('guardianMode', true);
  }

  static Future<void> disableGuardianMode() async {
    await _sharedPrefs.setBool('guardianMode', false);
  }

  static Future<void> syncBlockedAppsToNative(List<String> packages) async {
    await _sharedPrefs.setString('blockedApps', packages.join(','));
  }

  /// Stores each active app's daily limit so the native AccessibilityService
  /// can enforce it even while Flutter is in the background.
  /// Format: "com.google.android.youtube:60,com.instagram.android:30"
  static Future<void> syncAppLimitsToNative(List<BlockedApp> apps) async {
    final str = apps
        .where((a) => a.isActive && a.dailyLimitMinutes > 0)
        .map((a) => '${a.packageName}:${a.dailyLimitMinutes}')
        .join(',');
    await _sharedPrefs.setString('appLimits', str);
  }

  static Future<void> syncLiveTarget(String packageName, int limitMinutes) async {
    await _sharedPrefs.setString('liveTargetApp', packageName);
    await _sharedPrefs.setInt('liveSessionLimitSeconds', limitMinutes * 60);
    // Store as String to avoid Int32 overflow on millisecond timestamps
    await _sharedPrefs.setString(
        'liveSessionStart', DateTime.now().millisecondsSinceEpoch.toString());
  }

  static Future<void> clearLiveTarget() async {
    await _sharedPrefs.remove('liveTargetApp');
    await _sharedPrefs.remove('liveSessionLimitSeconds');
    await _sharedPrefs.remove('liveSessionStart');
  }

  static Future<void> syncScheduleHoursToNative(int startHour, int endHour) async {
    await _sharedPrefs.setInt('scheduleStartHour', startHour);
    await _sharedPrefs.setInt('scheduleEndHour', endHour);
  }

  static Future<void> syncBlockedUrlsToNative(List<String> urls) async {
    // Do NOT add 'flutter.' manually — Flutter adds it automatically.
    await _sharedPrefs.setString('blockedUrls', urls.join(','));
  }
}
