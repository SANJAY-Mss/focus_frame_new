import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/session_model.dart';
import '../services/storage_service.dart';
import '../core/constants.dart';

class StatsState {
  final List<Session> allSessions;
  final int todayFocusSeconds;
  final int weeklyFocusSeconds;
  final int totalFocusSeconds;
  final int currentStreak;
  final int completedCount;
  final int abortedCount;

  const StatsState({
    this.allSessions = const [],
    this.todayFocusSeconds = 0,
    this.weeklyFocusSeconds = 0,
    this.totalFocusSeconds = 0,
    this.currentStreak = 0,
    this.completedCount = 0,
    this.abortedCount = 0,
  });

  double get completionRate {
    final total = completedCount + abortedCount;
    if (total == 0) return 0;
    return completedCount / total;
  }

  String get formattedToday => formatSeconds(todayFocusSeconds);
  String get formattedWeekly => formatSeconds(weeklyFocusSeconds);
  String get formattedTotal => formatSeconds(totalFocusSeconds);

  static String formatSeconds(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m';
    return '${seconds}s';
  }
}

class StatsNotifier extends StateNotifier<StatsState> {
  StatsNotifier() : super(const StatsState()) {
    refresh();
  }

  void refresh() {
    final sessions = StorageService.getAllSessions();
    final todaySecs = StorageService.getTodayFocusSeconds();
    final weeklySecs = StorageService.getWeeklyFocusSeconds();
    final totalSecs = sessions
        .where((s) => s.isCompleted)
        .fold<int>(0, (sum, s) => sum + s.actualDurationSeconds);
    final streak = _computeStreak(sessions);
    final completed = sessions.where((s) => s.isCompleted).length;
    final aborted = sessions.where((s) => !s.isCompleted).length;

    state = StatsState(
      allSessions: sessions,
      todayFocusSeconds: todaySecs,
      weeklyFocusSeconds: weeklySecs,
      totalFocusSeconds: totalSecs,
      currentStreak: streak,
      completedCount: completed,
      abortedCount: aborted,
    );

    // Persist streak
    StorageService.saveSetting(AppConstants.keyStreakCount, streak);
  }

  int _computeStreak(List<Session> sessions) {
    final completedDays = sessions
        .where((s) => s.isCompleted)
        .map((s) => DateTime(s.timestamp.year, s.timestamp.month, s.timestamp.day))
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));

    if (completedDays.isEmpty) return 0;

    int streak = 0;
    DateTime current = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );

    for (final day in completedDays) {
      if (day == current || day == current.subtract(const Duration(days: 1))) {
        streak++;
        current = day;
      } else {
        break;
      }
    }
    return streak;
  }

  /// Returns daily focus totals for past 7 days [oldest → newest]
  List<int> getWeeklyBarData() {
    final sessions = StorageService.getAllSessions();
    final now = DateTime.now();
    return List.generate(7, (i) {
      final day = now.subtract(Duration(days: 6 - i));
      return sessions
          .where((s) =>
              s.isCompleted &&
              s.timestamp.year == day.year &&
              s.timestamp.month == day.month &&
              s.timestamp.day == day.day)
          .fold<int>(0, (sum, s) => sum + s.actualDurationSeconds);
    });
  }
}

final statsProvider = StateNotifierProvider<StatsNotifier, StatsState>(
  (ref) => StatsNotifier(),
);
