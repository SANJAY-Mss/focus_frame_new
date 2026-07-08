import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants.dart';
import '../models/intervention_model.dart';
import '../services/storage_service.dart';

class AppSettings {
  final InterventionMode mode;
  final int dailyLimitMinutes;
  final String geminiApiKey;
  final bool notificationsEnabled;
  final bool hapticEnabled;
  final int scheduleStartHour;
  final int scheduleEndHour;
  final List<String> blockedUrls;

  const AppSettings({
    this.mode = InterventionMode.normal,
    this.dailyLimitMinutes = AppConstants.defaultDailyLimitMinutes,
    this.geminiApiKey = AppConstants.geminiApiKey,
    this.notificationsEnabled = true,
    this.hapticEnabled = true,
    this.scheduleStartHour = 0,
    this.scheduleEndHour = 24,
    this.blockedUrls = const [],
  });

  AppSettings copyWith({
    InterventionMode? mode,
    int? dailyLimitMinutes,
    String? geminiApiKey,
    bool? notificationsEnabled,
    bool? hapticEnabled,
    int? scheduleStartHour,
    int? scheduleEndHour,
    List<String>? blockedUrls,
  }) {
    return AppSettings(
      mode: mode ?? this.mode,
      dailyLimitMinutes: dailyLimitMinutes ?? this.dailyLimitMinutes,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      hapticEnabled: hapticEnabled ?? this.hapticEnabled,
      scheduleStartHour: scheduleStartHour ?? this.scheduleStartHour,
      scheduleEndHour: scheduleEndHour ?? this.scheduleEndHour,
      blockedUrls: blockedUrls ?? this.blockedUrls,
    );
  }
}

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier() : super(const AppSettings()) {
    _load();
  }

  void _load() {
    final modeIndex = StorageService.getSetting<int>(AppConstants.keyInterventionMode) ?? 0;
    final limit = StorageService.getSetting<int>(AppConstants.keyDailyLimitMinutes) ??
        AppConstants.defaultDailyLimitMinutes;
    final apiKey = StorageService.getSetting<String>(AppConstants.keyGeminiApiKey) ??
        AppConstants.geminiApiKey;
    final startHour = StorageService.getSetting<int>('scheduleStartHour') ?? 0;
    final endHour = StorageService.getSetting<int>('scheduleEndHour') ?? 24;
    final bUrls = StorageService.getSetting<List<String>>('blockedUrls') ?? [];

    state = AppSettings(
      mode: InterventionMode.values[modeIndex],
      dailyLimitMinutes: limit,
      geminiApiKey: apiKey,
      scheduleStartHour: startHour,
      scheduleEndHour: endHour,
      blockedUrls: bUrls,
    );
    StorageService.syncIsAggressiveMode(InterventionMode.values[modeIndex] == InterventionMode.aggressive);
    StorageService.syncScheduleHoursToNative(startHour, endHour);
    StorageService.syncBlockedUrlsToNative(bUrls);
  }

  Future<void> setMode(InterventionMode mode) async {
    state = state.copyWith(mode: mode);
    await StorageService.saveSetting(AppConstants.keyInterventionMode, mode.index);
    await StorageService.syncIsAggressiveMode(mode == InterventionMode.aggressive);
  }

  Future<void> setDailyLimit(int minutes) async {
    state = state.copyWith(dailyLimitMinutes: minutes);
    await StorageService.saveSetting(AppConstants.keyDailyLimitMinutes, minutes);
  }

  Future<void> setGeminiApiKey(String key) async {
    state = state.copyWith(geminiApiKey: key);
    await StorageService.saveSetting(AppConstants.keyGeminiApiKey, key);
  }

  Future<void> toggleNotifications(bool val) async {
    state = state.copyWith(notificationsEnabled: val);
  }

  Future<void> toggleHaptic(bool val) async {
    state = state.copyWith(hapticEnabled: val);
  }

  Future<void> setScheduleStartHour(int hour) async {
    state = state.copyWith(scheduleStartHour: hour);
    await StorageService.saveSetting('scheduleStartHour', hour);
    await StorageService.syncScheduleHoursToNative(hour, state.scheduleEndHour);
  }

  Future<void> setScheduleEndHour(int hour) async {
    state = state.copyWith(scheduleEndHour: hour);
    await StorageService.saveSetting('scheduleEndHour', hour);
    await StorageService.syncScheduleHoursToNative(state.scheduleStartHour, hour);
  }

  Future<void> addBlockedUrl(String url) async {
    final updated = List<String>.from(state.blockedUrls)..add(url);
    state = state.copyWith(blockedUrls: updated);
    await StorageService.saveSetting('blockedUrls', updated);
    await StorageService.syncBlockedUrlsToNative(updated);
  }

  Future<void> removeBlockedUrl(String url) async {
    final updated = List<String>.from(state.blockedUrls)..remove(url);
    state = state.copyWith(blockedUrls: updated);
    await StorageService.saveSetting('blockedUrls', updated);
    await StorageService.syncBlockedUrlsToNative(updated);
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>(
  (ref) => SettingsNotifier(),
);
