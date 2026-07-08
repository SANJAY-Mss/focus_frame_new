import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_usage_model.dart';
import '../models/blocked_app_model.dart';
import '../services/usage_stats_service.dart';
import '../services/storage_service.dart';

class UsageState {
  final List<AppUsageRecord> records;
  final bool isLoading;
  final bool hasPermission;
  final String? error;

  const UsageState({
    this.records = const [],
    this.isLoading = true,
    this.hasPermission = false,
    this.error,
  });

  int get totalSecondsToday =>
      records.fold(0, (sum, r) => sum + r.usageSeconds);

  List<AppUsageRecord> get topApps => records.take(5).toList();

  AppUsageRecord? getRecord(String packageName) {
    try {
      return records.firstWhere((r) => r.packageName == packageName);
    } catch (_) {
      return null;
    }
  }

  UsageState copyWith({
    List<AppUsageRecord>? records,
    bool? isLoading,
    bool? hasPermission,
    String? error,
  }) {
    return UsageState(
      records: records ?? this.records,
      isLoading: isLoading ?? this.isLoading,
      hasPermission: hasPermission ?? this.hasPermission,
      error: error,
    );
  }
}

class UsageNotifier extends StateNotifier<UsageState> {
  UsageNotifier() : super(const UsageState()) {
    load();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true);
    try {
      final hasPermission = await UsageStatsService.checkPermission();
      if (!hasPermission) {
        state = state.copyWith(isLoading: false, hasPermission: false);
        return;
      }
      final records = await UsageStatsService.getTodayUsage();
      await StorageService.saveUsageRecords(records);
      state = state.copyWith(
        records: records,
        isLoading: false,
        hasPermission: true,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  bool isOverLimit(AppUsageRecord record, List<BlockedApp> blockedApps) {
    try {
      final blocked = blockedApps.firstWhere(
        (b) => b.packageName == record.packageName,
      );
      return record.usageSeconds >= blocked.dailyLimitMinutes * 60;
    } catch (_) {
      return false;
    }
  }

  double getLimitProgress(AppUsageRecord record, List<BlockedApp> blockedApps) {
    try {
      final blocked = blockedApps.firstWhere(
        (b) => b.packageName == record.packageName,
      );
      return (record.usageSeconds / (blocked.dailyLimitMinutes * 60)).clamp(0.0, 1.0);
    } catch (_) {
      return 0.0;
    }
  }
}

final usageProvider = StateNotifierProvider<UsageNotifier, UsageState>(
  (ref) => UsageNotifier(),
);
