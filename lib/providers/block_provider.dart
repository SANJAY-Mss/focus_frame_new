import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/blocked_app_model.dart';
import '../services/storage_service.dart';

class BlockState {
  final List<BlockedApp> blockedApps;
  final bool isLoading;

  const BlockState({
    this.blockedApps = const [],
    this.isLoading = false,
  });

  bool isBlocked(String packageName) {
    try {
      final app = blockedApps.firstWhere((a) => a.packageName == packageName);
      return app.isActive && app.isCurrentlyBlocked;
    } catch (_) {
      return false;
    }
  }

  BlockedApp? getConfig(String packageName) {
    try {
      return blockedApps.firstWhere((a) => a.packageName == packageName);
    } catch (_) {
      return null;
    }
  }

  BlockState copyWith({
    List<BlockedApp>? blockedApps,
    bool? isLoading,
  }) {
    return BlockState(
      blockedApps: blockedApps ?? this.blockedApps,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class BlockNotifier extends StateNotifier<BlockState> {
  BlockNotifier() : super(const BlockState()) {
    _load();
  }

  void _load() {
    final apps = StorageService.getAllBlockedApps();
    state = state.copyWith(blockedApps: apps);
    _syncNative();
  }

  void _syncNative() {
    final activeBlocks = state.blockedApps
        .where((app) => app.isCurrentlyBlocked)
        .map((app) => app.packageName)
        .toList();
    StorageService.syncBlockedAppsToNative(activeBlocks);
    // Sync ALL active app limits to native so AccessibilityService
    // can enforce daily limits even while Focus Frame is backgrounded.
    StorageService.syncAppLimitsToNative(state.blockedApps);
  }

  Future<void> addOrUpdate(BlockedApp app) async {
    await StorageService.saveBlockedApp(app);
    _load();
  }

  Future<void> remove(String packageName) async {
    await StorageService.deleteBlockedApp(packageName);
    _load();
  }

  Future<void> toggleActive(String packageName) async {
    final app = state.getConfig(packageName);
    if (app == null) return;
    await StorageService.saveBlockedApp(app.copyWith(isActive: !app.isActive));
    _load();
  }

  Future<void> blockUntilMidnight(String packageName) async {
    final app = state.getConfig(packageName);
    if (app == null) return;
    final midnight = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day + 1,
    );
    await StorageService.saveBlockedApp(
      app.copyWith(isActive: true, blockedUntil: midnight),
    );
    _load();
  }

  Future<void> unblock(String packageName) async {
    final app = state.getConfig(packageName);
    if (app == null) return;
    await StorageService.saveBlockedApp(
      app.copyWith(clearBlockedUntil: true),
    );
    _load();
  }
}

final blockProvider = StateNotifierProvider<BlockNotifier, BlockState>(
  (ref) => BlockNotifier(),
);
