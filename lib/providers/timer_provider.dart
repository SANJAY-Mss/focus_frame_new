import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vibration/vibration.dart';
import '../models/session_model.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../services/app_block_service.dart';

enum TimerState { initial, running, paused, finished }

class TimerModel {
  final TimerState state;
  final int remainingSeconds;
  final String taskName;
  final int totalDuration;

  const TimerModel({
    required this.state,
    required this.remainingSeconds,
    this.taskName = '',
    this.totalDuration = 0,
  });

  double get progress {
    if (totalDuration == 0) return 0.0;
    return (totalDuration - remainingSeconds) / totalDuration;
  }

  String get formattedTime {
    final m = (remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (remainingSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  TimerModel copyWith({
    TimerState? state,
    int? remainingSeconds,
    String? taskName,
    int? totalDuration,
  }) {
    return TimerModel(
      state: state ?? this.state,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      taskName: taskName ?? this.taskName,
      totalDuration: totalDuration ?? this.totalDuration,
    );
  }
}

class TimerNotifier extends StateNotifier<TimerModel> {
  TimerNotifier()
      : super(const TimerModel(state: TimerState.initial, remainingSeconds: 0));

  Timer? _ticker;
  DateTime? _plannedEndTime;
  String _taskName = '';
  int _totalDuration = 0;
  DateTime? _startTime;

  void start(String taskName, int durationSeconds) {
    _taskName = taskName;
    _totalDuration = durationSeconds;
    _startTime = DateTime.now();
    _plannedEndTime = DateTime.now().add(Duration(seconds: durationSeconds));

    state = TimerModel(
      state: TimerState.running,
      remainingSeconds: durationSeconds,
      taskName: taskName,
      totalDuration: durationSeconds,
    );
    _runTicker();
    _startFocusGuard(durationSeconds);
  }

  Future<void> _startFocusGuard(int durationSeconds) async {
    // Sentinel package name tells the service it is in fullscreen guard mode.
    // The service will show an overlay whenever ANY external app is opened.
    const guardKey = '__focus_guard__';
    await StorageService.syncLiveTarget(guardKey, (durationSeconds ~/ 60) + 1);
    await AppBlockService.startLiveTracking(
      packageName: guardKey,
      limitSeconds: durationSeconds,
    );
  }

  void pause() {
    if (state.state != TimerState.running) return;
    _ticker?.cancel();
    state = state.copyWith(state: TimerState.paused);
  }

  void resume() {
    if (state.state != TimerState.paused) return;
    _plannedEndTime = DateTime.now().add(Duration(seconds: state.remainingSeconds));
    state = state.copyWith(state: TimerState.running);
    _runTicker();
  }

  void quitEarly() => _finishSession(completed: false);

  void _runTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_plannedEndTime == null) return;
      final remaining = _plannedEndTime!.difference(DateTime.now()).inSeconds;
      if (remaining <= 0) {
        _finishSession(completed: true);
      } else {
        state = state.copyWith(remainingSeconds: remaining);
      }
    });
  }

  Future<void> _finishSession({required bool completed}) async {
    _ticker?.cancel();

    final session = Session(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      taskName: _taskName,
      durationInSeconds: _totalDuration,
      timestamp: _startTime ?? DateTime.now(),
      isCompleted: completed,
      endTime: DateTime.now(),
    );

    await StorageService.saveSession(session);
    state = state.copyWith(state: TimerState.finished, remainingSeconds: 0);

    // Stop the native Focus Guard service when session ends
    await AppBlockService.stopLiveTracking();
    await StorageService.clearLiveTarget();

    if (completed) {
      try {
        if (await Vibration.hasVibrator() ?? false) {
          Vibration.vibrate(pattern: [0, 400, 200, 400, 200, 800]);
        }
      } catch (_) {}
      NotificationService.showSessionComplete(_taskName);
    }
  }

  void reset() {
    _ticker?.cancel();
    state = const TimerModel(state: TimerState.initial, remainingSeconds: 0);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

final timerProvider = StateNotifierProvider<TimerNotifier, TimerModel>(
  (ref) => TimerNotifier(),
);
