import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../providers/block_provider.dart';
import '../../providers/settings_provider.dart';
import '../../models/blocked_app_model.dart';
import 'block_challenge_screen.dart';
import '../../widgets/app_icon_widget.dart';

class BlockingScreen extends ConsumerWidget {
  const BlockingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                    Text('App Limits', style: AppTypography.h2),
                    Text(
                      'Control how long you spend on each app',
                      style: AppTypography.body.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    // Info card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withOpacity(0.15),
                            AppColors.cyan.withOpacity(0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_rounded, color: AppColors.primary, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Add apps from the Usage screen. When the limit is reached, an intervention will trigger.',
                              style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _BlockedUrlsSection(),
                    const SizedBox(height: 24),
                    Text('Configured Apps', style: AppTypography.h3),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            if (blocks.blockedApps.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.shield_outlined,
                          color: AppColors.textHint, size: 64),
                      const SizedBox(height: 16),
                      Text('No limits set yet',
                          style: AppTypography.h3.copyWith(color: AppColors.textSecondary)),
                      const SizedBox(height: 8),
                      Text(
                        'Go to App Usage and tap "Set Limit"\non apps you want to control.',
                        style: AppTypography.body.copyWith(color: AppColors.textHint),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _BlockedAppTile(
                      app: blocks.blockedApps[i],
                      onToggle: () => ref
                          .read(blockProvider.notifier)
                          .toggleActive(blocks.blockedApps[i].packageName),
                      onDelete: () => ref
                          .read(blockProvider.notifier)
                          .remove(blocks.blockedApps[i].packageName),
                      onBlockNow: () => ref
                          .read(blockProvider.notifier)
                          .blockUntilMidnight(blocks.blockedApps[i].packageName),
                      onChallenge: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BlockChallengeScreen(
                            appName: blocks.blockedApps[i].appName,
                            packageName: blocks.blockedApps[i].packageName,
                          ),
                        ),
                      ),
                    ),
                    childCount: blocks.blockedApps.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BlockedAppTile extends StatelessWidget {
  final BlockedApp app;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onBlockNow;
  final VoidCallback onChallenge;

  const _BlockedAppTile({
    required this.app,
    required this.onToggle,
    required this.onDelete,
    required this.onBlockNow,
    required this.onChallenge,
  });

  @override
  Widget build(BuildContext context) {
    final isActivelyBlocked = app.isCurrentlyBlocked;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isActivelyBlocked
              ? AppColors.error.withOpacity(0.3)
              : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                AppIconWidget(
                  packageName: app.packageName,
                  appName: app.appName,
                  size: 48,
                  fallbackColor: app.isActive ? AppColors.primary : AppColors.textHint,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.appName,
                        style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        isActivelyBlocked
                            ? '🔒 Blocked until midnight'
                            : 'Limit: ${app.dailyLimitMinutes} min/day',
                        style: AppTypography.bodySmall.copyWith(
                          color: isActivelyBlocked
                              ? AppColors.error
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: app.isActive,
                  onChanged: (_) => onToggle(),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: onBlockNow,
                  icon: const Icon(Icons.block_rounded, size: 14),
                  label: const Text('Block Now'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                    textStyle: AppTypography.caption,
                  ),
                ),
                TextButton.icon(
                  onPressed: onChallenge,
                  icon: const Icon(Icons.calculate_rounded, size: 14),
                  label: const Text('Challenge'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.amber,
                    textStyle: AppTypography.caption,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.textHint, size: 18),
                  onPressed: onDelete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BlockedUrlsSection extends ConsumerStatefulWidget {
  @override
  ConsumerState<_BlockedUrlsSection> createState() => _BlockedUrlsSectionState();
}

class _BlockedUrlsSectionState extends ConsumerState<_BlockedUrlsSection> {
  final TextEditingController _ctrl = TextEditingController();

  void _add() {
    final text = _ctrl.text.trim();
    if (text.isNotEmpty) {
      ref.read(settingsProvider.notifier).addBlockedUrl(text.toLowerCase());
      _ctrl.clear();
      FocusScope.of(context).unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final urls = settings.blockedUrls;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Blocked Websites', style: AppTypography.h3),
        const SizedBox(height: 4),
        Text('Block specific domains (e.g. youtube.com) directly inside your browser.', style: AppTypography.bodySmall),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                style: AppTypography.body,
                decoration: InputDecoration(
                  hintText: 'e.g. facebook.com',
                  hintStyle: AppTypography.body.copyWith(color: AppColors.textHint),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onSubmitted: (_) => _add(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: _add,
              icon: const Icon(Icons.add_circle_rounded),
              color: AppColors.primary,
              iconSize: 32,
            ),
          ],
        ),
        if (urls.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: urls.map((u) {
              return Chip(
                label: Text(u, style: AppTypography.caption),
                backgroundColor: AppColors.surface2,
                deleteIcon: const Icon(Icons.close_rounded, size: 16, color: AppColors.error),
                onDeleted: () => ref.read(settingsProvider.notifier).removeBlockedUrl(u),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
