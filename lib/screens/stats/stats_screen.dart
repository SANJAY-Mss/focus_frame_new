import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../providers/stats_provider.dart';
import '../../models/session_model.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);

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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Statistics', style: AppTypography.h2),
                        IconButton(
                          icon: const Icon(Icons.refresh_rounded,
                              color: AppColors.textSecondary),
                          onPressed: () => ref.read(statsProvider.notifier).refresh(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Summary grid
                    _SummaryGrid(stats: stats),
                    const SizedBox(height: 28),
                    // Weekly bar chart
                    Text('Last 7 Days', style: AppTypography.h3),
                    const SizedBox(height: 16),
                    _WeeklyChart(
                      data: ref.read(statsProvider.notifier).getWeeklyBarData(),
                    ),
                    const SizedBox(height: 28),
                    // Completion rate
                    _CompletionCard(stats: stats),
                    const SizedBox(height: 28),
                    Text('Session History', style: AppTypography.h3),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            if (stats.allSessions.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.timer_outlined,
                          color: AppColors.textHint, size: 64),
                      const SizedBox(height: 16),
                      Text('No sessions yet',
                          style: AppTypography.h3.copyWith(
                              color: AppColors.textSecondary)),
                      const SizedBox(height: 8),
                      Text('Start your first focus session!',
                          style: AppTypography.body.copyWith(
                              color: AppColors.textHint)),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _SessionCard(session: stats.allSessions[i]),
                    childCount: stats.allSessions.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  final StatsState stats;
  const _SummaryGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.5,
      children: [
        _GridStat(label: 'Today', value: stats.formattedToday, color: AppColors.primary, icon: Icons.today_rounded),
        _GridStat(label: 'This Week', value: stats.formattedWeekly, color: AppColors.cyan, icon: Icons.calendar_view_week_rounded),
        _GridStat(label: 'All Time', value: stats.formattedTotal, color: AppColors.emerald, icon: Icons.all_inclusive_rounded),
        _GridStat(label: 'Streak', value: '${stats.currentStreak} days 🔥', color: AppColors.warning, icon: Icons.local_fire_department_rounded),
      ],
    );
  }
}

class _GridStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _GridStat({required this.label, required this.value, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 22),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: AppTypography.h3.copyWith(color: color, fontSize: 18)),
              Text(label, style: AppTypography.caption),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  final List<int> data; // seconds per day, [oldest...newest]
  const _WeeklyChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxVal = data.isEmpty ? 1 : data.reduce((a, b) => a > b ? a : b);
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final now = DateTime.now();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 100,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (i) {
                final seconds = data.length > i ? data[i] : 0;
                final ratio = maxVal == 0 ? 0.0 : seconds / maxVal;
                final isToday = i == 6;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: 80 * ratio.clamp(0.04, 1.0),
                          decoration: BoxDecoration(
                            gradient: isToday
                                ? AppColors.primaryGradient
                                : LinearGradient(
                                    colors: [
                                      AppColors.primary.withOpacity(0.5),
                                      AppColors.primary.withOpacity(0.3),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(7, (i) {
              final isToday = i == 6;
              return Expanded(
                child: Text(
                  days[(now.weekday - 7 + i) % 7],
                  style: AppTypography.caption.copyWith(
                    color: isToday ? AppColors.primary : AppColors.textHint,
                    fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                  ),
                  textAlign: TextAlign.center,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _CompletionCard extends StatelessWidget {
  final StatsState stats;
  const _CompletionCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final pct = (stats.completionRate * 100).toInt();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: stats.completionRate,
                  strokeWidth: 6,
                  backgroundColor: AppColors.surface2,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.emerald),
                ),
                Text(
                  '$pct%',
                  style: AppTypography.label.copyWith(color: AppColors.emerald),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Completion Rate', style: AppTypography.h3),
                const SizedBox(height: 4),
                Text(
                  '${stats.completedCount} completed · ${stats.abortedCount} aborted',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  final Session session;
  const _SessionCard({required this.session});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('MMM d, h:mm a');
    final dur = StatsState.formatSeconds(session.actualDurationSeconds);
    final isCompleted = session.isCompleted;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (isCompleted ? AppColors.emerald : AppColors.error).withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (isCompleted ? AppColors.emerald : AppColors.error).withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isCompleted ? Icons.check_rounded : Icons.close_rounded,
              color: isCompleted ? AppColors.emerald : AppColors.error,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(session.taskName,
                    style: AppTypography.body.copyWith(fontWeight: FontWeight.w500)),
                Text(fmt.format(session.timestamp), style: AppTypography.caption),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(dur, style: AppTypography.body.copyWith(fontWeight: FontWeight.w600)),
              Text(
                isCompleted ? 'Completed' : 'Aborted',
                style: AppTypography.caption.copyWith(
                  color: isCompleted ? AppColors.emerald : AppColors.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
