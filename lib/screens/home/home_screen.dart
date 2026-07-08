import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../providers/stats_provider.dart';
import '../../providers/usage_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/intervention_provider.dart';
import '../../models/intervention_model.dart';
import '../timer/timer_screen.dart';
import '../intervention/intervention_screen.dart';
import '../../widgets/app_icon_widget.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    final usage = ref.watch(usageProvider);
    final settings = ref.watch(settingsProvider);
    final intervention = ref.watch(interventionProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _greeting(),
                                  style: AppTypography.body.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text('Focus Frame', style: AppTypography.h2),
                              ],
                            ),
                            _ModeChip(mode: settings.mode),
                          ],
                        ),
                        const SizedBox(height: 28),

                        // Today stats row
                        Row(
                          children: [
                            Expanded(
                              child: _StatMini(
                                label: 'Focus Today',
                                value: stats.formattedToday,
                                icon: Icons.timer_rounded,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _StatMini(
                                label: 'Streak',
                                value: '${stats.currentStreak} 🔥',
                                icon: Icons.local_fire_department_rounded,
                                color: AppColors.warning,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _StatMini(
                                label: 'Sessions',
                                value: '${stats.completedCount}',
                                icon: Icons.check_circle_rounded,
                                color: AppColors.emerald,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),

                        // Start Focus CTA
                        _FocusCTA(),
                        const SizedBox(height: 28),

                        // Top usage apps today
                        if (!usage.isLoading && usage.records.isNotEmpty) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Today's Usage", style: AppTypography.h3),
                              Text(
                                _formatTotal(usage.totalSecondsToday),
                                style: AppTypography.body.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ...usage.topApps.map((app) => _AppUsageRow(
                                packageName: app.packageName,
                                appName: app.appName,
                                usage: app.formattedUsage,
                                usageSeconds: app.usageSeconds,
                                color: _usageColor(app.usageSeconds),
                              )),
                        ],
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            // Intervention overlay
            if (intervention.isShowing)
              InterventionScreen(
                onDismiss: () => ref.read(interventionProvider.notifier).dismiss(),
              ),
          ],
        ),
      ),
    );
  }

  String _formatTotal(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    return h > 0 ? '${h}h ${m}m total' : '${m}m total';
  }

  Color _usageColor(int seconds) {
    final minutes = seconds ~/ 60;
    if (minutes < 30) return AppColors.emerald;
    if (minutes < 60) return AppColors.amber;
    return AppColors.error;
  }
}

class _ModeChip extends StatelessWidget {
  final InterventionMode mode;
  const _ModeChip({required this.mode});

  @override
  Widget build(BuildContext context) {
    final isAggressive = mode == InterventionMode.aggressive;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: isAggressive ? AppColors.dangerGradient : AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isAggressive ? AppColors.error : AppColors.primary).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAggressive ? Icons.shield_rounded : Icons.spa_rounded,
            color: Colors.white,
            size: 14,
          ),
          const SizedBox(width: 6),
          Text(
            isAggressive ? 'Aggressive' : 'Normal',
            style: AppTypography.label.copyWith(color: Colors.white, letterSpacing: 0.5),
          ),
        ],
      ),
    );
  }
}

class _StatMini extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatMini({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTypography.h3.copyWith(color: color, fontSize: 18),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTypography.caption),
        ],
      ),
    );
  }
}

class _FocusCTA extends ConsumerStatefulWidget {
  @override
  ConsumerState<_FocusCTA> createState() => _FocusCTAState();
}

class _FocusCTAState extends ConsumerState<_FocusCTA> {
  final _taskCtrl = TextEditingController();
  int _minutes = 25;

  @override
  void dispose() {
    _taskCtrl.dispose();
    super.dispose();
  }

  void _start() {
    final task = _taskCtrl.text.trim();
    if (task.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Enter what you\'re focusing on!',
              style: AppTypography.body.copyWith(color: AppColors.textPrimary)),
          backgroundColor: AppColors.surface2,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) =>
            TimerScreen(taskName: task, durationSeconds: _minutes * 60),
        transitionsBuilder: (_, anim, __, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGlow,
            blurRadius: 30,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.center_focus_strong_rounded,
                    color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Text('Start Focus Session', style: AppTypography.h3),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _taskCtrl,
            style: AppTypography.body,
            decoration: InputDecoration(
              hintText: 'What are you working on?',
              hintStyle: AppTypography.body.copyWith(color: AppColors.textHint),
              filled: true,
              fillColor: AppColors.surface2,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primary, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                '$_minutes min',
                style: AppTypography.body.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Expanded(
                child: Slider(
                  value: _minutes.toDouble(),
                  min: 1,
                  max: 120,
                  divisions: 119,
                  onChanged: (v) => setState(() => _minutes = v.toInt()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: Container(
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryGlow,
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                label: Text(
                  'START FOCUS',
                  style: AppTypography.button.copyWith(
                    color: Colors.white,
                    letterSpacing: 1.5,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppUsageRow extends StatelessWidget {
  final String packageName;
  final String appName;
  final String usage;
  final int usageSeconds;
  final Color color;

  const _AppUsageRow({
    required this.packageName,
    required this.appName,
    required this.usage,
    required this.usageSeconds,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    const maxSeconds = 3 * 3600; // 3 hours as max bar
    final progress = (usageSeconds / maxSeconds).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          AppIconWidget(
            packageName: packageName,
            appName: appName,
            size: 40,
            fallbackColor: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(appName, style: AppTypography.body.copyWith(fontWeight: FontWeight.w500)),
                    Text(usage, style: AppTypography.bodySmall.copyWith(color: color)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: AppColors.surface2,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
