import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../providers/usage_provider.dart';
import '../../providers/block_provider.dart';
import '../../providers/intervention_provider.dart';
import '../../models/app_usage_model.dart';
import '../../models/blocked_app_model.dart';
import '../../widgets/app_icon_widget.dart';
import '../../services/app_block_service.dart';
import '../../services/storage_service.dart';

class UsageScreen extends ConsumerWidget {
  const UsageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(usageProvider);
    final blocks = ref.watch(blockProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('App Usage', style: AppTypography.h2),
                    Text(
                      'Today\'s screen time breakdown',
                      style: AppTypography.body.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    // Total usage summary
                    if (!usage.isLoading)
                      _TotalUsageCard(totalSeconds: usage.totalSecondsToday),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('App Breakdown', style: AppTypography.h3),
                        TextButton.icon(
                          onPressed: () => ref.read(usageProvider.notifier).load(),
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Refresh'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            textStyle: AppTypography.buttonSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            if (usage.isLoading)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (!usage.hasPermission)
              SliverFillRemaining(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.lock_rounded, size: 64, color: AppColors.textSecondary),
                        const SizedBox(height: 16),
                        Text('Usage Access Required', style: AppTypography.h2),
                        const SizedBox(height: 8),
                        Text(
                          'Focus Frame needs permission to track which apps you are using to build your daily summary.',
                          textAlign: TextAlign.center,
                          style: AppTypography.body.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () async {
                            await AppBlockService.openUsageAccessSettings();
                            // Optional: load again after they return
                            if (context.mounted) {
                              ref.read(usageProvider.notifier).load();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text('Open Settings', style: AppTypography.button.copyWith(color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final app = usage.records[index];
                      final blockConfig = blocks.getConfig(app.packageName);
                      final limitMinutes = blockConfig?.dailyLimitMinutes ?? 60;
                      final progress =
                          (app.usageSeconds / (limitMinutes * 60)).clamp(0.0, 1.0);
                      final isOver = app.usageSeconds >= limitMinutes * 60;

                      return _AppUsageCard(
                        app: app,
                        limitMinutes: limitMinutes,
                        progress: progress,
                        isOver: isOver,
                        isBlocked: blockConfig?.isActive == true,
                        onTriggerIntervention: () {
                          ref.read(interventionProvider.notifier).trigger(
                                appName: app.appName,
                                minutesOnApp: app.usageSeconds ~/ 60,
                              );
                        },
                        onAddBlock: () {
                          _showAddBlockDialog(context, ref, app);
                        },
                        onLiveTrack: () {
                          _showLiveTrackDialog(context, ref, app);
                        },
                      );
                    },
                    childCount: usage.records.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showAddBlockDialog(
      BuildContext context, WidgetRef ref, AppUsageRecord app) {
    int limitMins = 60;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Block ${app.appName}', style: AppTypography.h3),
              const SizedBox(height: 8),
              Text('Set a daily usage limit',
                  style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 24),
              Row(
                children: [
                  Text(
                    '$limitMins min',
                    style: AppTypography.h3.copyWith(color: AppColors.primary),
                  ),
                  Expanded(
                    child: Slider(
                      value: limitMins.toDouble(),
                      min: 1,
                      max: 180,
                      divisions: 179,
                      onChanged: (v) => setSheetState(() => limitMins = v.toInt()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    ref.read(blockProvider.notifier).addOrUpdate(
                          BlockedApp(
                            packageName: app.packageName,
                            appName: app.appName,
                            dailyLimitMinutes: limitMins,
                            isActive: true,
                          ),
                        );
                    Navigator.pop(ctx);
                  },
                  child: const Text('Add Limit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLiveTrackDialog(
      BuildContext context, WidgetRef ref, AppUsageRecord app) {
    int liveMins = 15;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Live Track ${app.appName}', style: AppTypography.h3),
              const SizedBox(height: 8),
              Text('A native countdown overlay will appear when using this app.',
                  style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 24),
              Row(
                children: [
                  Text(
                    '$liveMins min',
                    style: AppTypography.h3.copyWith(color: AppColors.primary),
                  ),
                  Expanded(
                    child: Slider(
                      value: liveMins.toDouble(),
                      min: 1,
                      max: 120,
                      divisions: 119,
                      onChanged: (v) => setSheetState(() => liveMins = v.toInt()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    // 1. Check SYSTEM_ALERT_WINDOW permission
                    final hasOverlay = await AppBlockService.checkOverlayPermission();
                    if (!hasOverlay) {
                      if (context.mounted) {
                        showDialog(
                          context: context,
                          builder: (_) => AlertDialog(
                            backgroundColor: AppColors.surface,
                            title: Text('Overlay Permission Required',
                                style: AppTypography.h3),
                            content: Text(
                              'Focus Frame needs "Display over other apps" permission to show the live countdown timer on top of other apps.\n\nTap Grant to open settings.',
                              style: AppTypography.body.copyWith(
                                  color: AppColors.textSecondary),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: Text('Cancel',
                                    style: AppTypography.button.copyWith(
                                        color: AppColors.textSecondary)),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  AppBlockService.openOverlaySettings();
                                },
                                child: Text('Grant',
                                    style: AppTypography.button.copyWith(
                                        color: AppColors.primary)),
                              ),
                            ],
                          ),
                        );
                      }
                      return;
                    }
                    // 2. Start native ForegroundService
                    final limitSeconds = liveMins * 60;
                    await AppBlockService.startLiveTracking(
                      packageName: app.packageName,
                      limitSeconds: limitSeconds,
                    );
                    // 3. Also sync to SharedPreferences for Accessibility Service fallback
                    await StorageService.syncLiveTarget(app.packageName, liveMins);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(
                            'Live Tracking active for ${app.appName}'),
                        backgroundColor: AppColors.surface2,
                      ));
                    }
                  },
                  child: Text('Start Live Tracking', style: AppTypography.button.copyWith(color: Colors.white)),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () async {
                    await AppBlockService.stopLiveTracking();
                    await StorageService.clearLiveTarget();
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Live Tracking stopped')),
                      );
                    }
                  },
                  child: Text('Stop current session', style: AppTypography.buttonSmall.copyWith(color: AppColors.error)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TotalUsageCard extends StatelessWidget {
  final int totalSeconds;
  const _TotalUsageCard({required this.totalSeconds});

  @override
  Widget build(BuildContext context) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final isHigh = totalSeconds > 3 * 3600;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: isHigh ? AppColors.dangerGradient : AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isHigh ? AppColors.error : AppColors.primary).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.phone_android_rounded, color: Colors.white, size: 36),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${hours}h ${minutes}m',
                  style: AppTypography.h2.copyWith(color: Colors.white),
                ),
                Text(
                  isHigh
                      ? '⚠️ High usage today — time to focus!'
                      : '📊 Total screen time today',
                  style: AppTypography.body.copyWith(color: Colors.white.withOpacity(0.8)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppUsageCard extends StatelessWidget {
  final AppUsageRecord app;
  final int limitMinutes;
  final double progress;
  final bool isOver;
  final bool isBlocked;
  final VoidCallback onTriggerIntervention;
  final VoidCallback onAddBlock;
  final VoidCallback onLiveTrack;

  const _AppUsageCard({
    required this.app,
    required this.limitMinutes,
    required this.progress,
    required this.isOver,
    required this.isBlocked,
    required this.onTriggerIntervention,
    required this.onAddBlock,
    required this.onLiveTrack,
  });

  @override
  Widget build(BuildContext context) {
    final color = isOver
        ? AppColors.error
        : progress > 0.7
            ? AppColors.amber
            : AppColors.emerald;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isOver ? AppColors.error.withOpacity(0.4) : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              AppIconWidget(
                packageName: app.packageName,
                appName: app.appName,
                size: 48,
                fallbackColor: color,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            app.appName,
                            style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (isBlocked)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.error.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '🔒 Limited',
                              style: AppTypography.caption.copyWith(color: AppColors.error),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${app.formattedUsage} of ${limitMinutes}m limit',
                      style: AppTypography.bodySmall.copyWith(color: color),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${app.launches} launches today',
                      style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                app.formattedUsage,
                style: AppTypography.h3.copyWith(color: color, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.surface2,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onLiveTrack,
              icon: const Icon(Icons.timer_rounded, size: 16),
              label: const Text('Live Tracker Overlay'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                padding: const EdgeInsets.symmetric(vertical: 10),
                textStyle: AppTypography.buttonSmall,
              ),
            ),
          ),
          if (isOver) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onTriggerIntervention,
                    icon: const Icon(Icons.psychology_rounded, size: 16),
                    label: const Text('Intervene'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.amber,
                      side: const BorderSide(color: AppColors.amber),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      textStyle: AppTypography.buttonSmall,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onAddBlock,
                    icon: const Icon(Icons.block_rounded, size: 16),
                    label: const Text('Set Limit'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      textStyle: AppTypography.buttonSmall,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
