import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import '../screens/home/home_screen.dart';
import '../screens/usage/usage_screen.dart';
import '../screens/blocking/blocking_screen.dart';
import '../screens/stats/stats_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../providers/usage_provider.dart';
import '../providers/block_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/intervention_provider.dart';
import '../models/intervention_model.dart';
import '../services/app_block_service.dart';
import '../services/storage_service.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;

  // Periodic check when app is IN the foreground (only reliable time for Dart timers)
  Timer? _foregroundCheckTimer;

  // Cooldown map so we don't spam intervention every 2 min
  final Map<String, DateTime> _lastInterventions = {};

  final _screens = const [
    HomeScreen(),
    UsageScreen(),
    BlockingScreen(),
    StatsScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Start persistent native Guardian service immediately on app open.
    // Guardian mode runs in the background even when Focus Frame is closed.
    _startGuardian();

    // Check if AccessibilityService left a pending intervention (e.g. from background)
    Future.delayed(const Duration(seconds: 1), _checkPendingIntervention);

    // Also poll in foreground every 2 minutes for intervention popups (Normal Mode)
    _foregroundCheckTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      _runForegroundCheck();
    });

    // First check 20 seconds after startup
    Future.delayed(const Duration(seconds: 20), _runForegroundCheck);
  }

  Future<void> _startGuardian() async {
    // Sync current settings to SharedPrefs so native service can read them
    final settings = ref.read(settingsProvider);
    final blocks   = ref.read(blockProvider);
    await StorageService.syncIsAggressiveMode(
      settings.mode == InterventionMode.aggressive,
    );
    // Sync all tracked app limits so AccessibilityService can enforce them
    await StorageService.syncAppLimitsToNative(blocks.blockedApps);
    await StorageService.enableGuardianMode();
    await AppBlockService.startGuardianMode();
  }

  /// Runs ONLY when Focus Frame is in the foreground.
  /// Refreshes usage data and shows Normal Mode intervention popups.
  Future<void> _runForegroundCheck() async {
    if (!mounted) return;
    await ref.read(usageProvider.notifier).load();
    if (!mounted) return;

    final usageState   = ref.read(usageProvider);
    final blockState   = ref.read(blockProvider);
    final settings     = ref.read(settingsProvider);
    final intervention = ref.read(interventionProvider);

    // Don't stack intervention screens
    if (intervention.isShowing) return;

    // In aggressive mode, the native service handles everything — skip
    if (settings.mode == InterventionMode.aggressive) return;

    for (final record in usageState.records) {
      final config = blockState.getConfig(record.packageName);
      if (config == null || !config.isActive) continue;

      final limitSeconds = config.dailyLimitMinutes * 60;
      if (record.usageSeconds < limitSeconds) continue;

      // 10-minute cooldown per app
      final last = _lastInterventions[record.packageName];
      if (last != null && DateTime.now().difference(last).inMinutes < 10) continue;

      _lastInterventions[record.packageName] = DateTime.now();

      // Show AI task intervention in Normal Mode
      ref.read(interventionProvider.notifier).trigger(
        appName: record.appName,
        minutesOnApp: record.usageSeconds ~/ 60,
      );
      break; // one at a time
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    // When user returns to Focus Frame from another app, check pending intervention first
    if (lifecycleState == AppLifecycleState.resumed) {
      Future.delayed(const Duration(milliseconds: 300), _checkPendingIntervention);
    }
  }

  /// Checks if the native AccessibilityService left a pending intervention request.
  /// This is how Normal Mode fires AI tasks from the background.
  Future<void> _checkPendingIntervention() async {
    if (!mounted) return;
    final pending = await AppBlockService.getPendingIntervention();
    if (pending == null) return;

    final appPkg  = pending['app'] as String? ?? '';
    final minutes = pending['minutes'] as int? ?? 0;
    if (appPkg.isEmpty) return;

    // Clear it immediately so it doesn't re-trigger on next resume
    await AppBlockService.clearPendingIntervention();
    if (!mounted) return;

    // Don't stack intervention screens
    if (ref.read(interventionProvider).isShowing) return;

    // Resolve package name to a display name (use the package as fallback)
    final records = ref.read(usageProvider).records;
    final appName = records
        .where((r) => r.packageName == appPkg)
        .map((r) => r.appName)
        .firstOrNull ?? appPkg;

    ref.read(interventionProvider.notifier).trigger(
      appName: appName,
      minutesOnApp: minutes,
    );
  }

  @override
  void dispose() {
    _foregroundCheckTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _items = [
    _NavItem(icon: Icons.home_rounded, label: 'Home'),
    _NavItem(icon: Icons.bar_chart_rounded, label: 'Usage'),
    _NavItem(icon: Icons.shield_rounded, label: 'Limits'),
    _NavItem(icon: Icons.analytics_rounded, label: 'Stats'),
    _NavItem(icon: Icons.settings_rounded, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(
            _items.length,
            (i) => _NavButton(
              item: _items[i],
              isSelected: i == currentIndex,
              onTap: () => onTap(i),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}

class _NavButton extends StatelessWidget {
  final _NavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              item.icon,
              color: isSelected ? AppColors.primary : AppColors.textHint,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              style: AppTypography.caption.copyWith(
                color: isSelected ? AppColors.primary : AppColors.textHint,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
