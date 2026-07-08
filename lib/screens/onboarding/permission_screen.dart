import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../services/storage_service.dart';
import '../../widgets/bottom_nav.dart';
import '../../services/usage_stats_service.dart';
import '../../services/app_block_service.dart';
import '../../services/notification_service.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool _loading = false;

  void _continue() async {
    if (_loading) return;
    setState(() => _loading = true);

    // Mark onboarding done regardless — user can grant permissions from inside the app
    await StorageService.setOnboardingDone();

    final hasUsage = await UsageStatsService.checkPermission();
    if (!hasUsage) {
      // Open settings so they can grant it — we navigate immediately after
      await AppBlockService.openUsageAccessSettings();
      await Future.delayed(const Duration(milliseconds: 500));
    }

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const MainShell(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Text('One More\nThing', style: AppTypography.h1),
              const SizedBox(height: 12),
              Text(
                'For the best experience, Focus Frame needs these permissions:',
                style: AppTypography.body.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 40),
              _PermissionTile(
                icon: Icons.bar_chart_rounded,
                color: AppColors.primary,
                title: 'Usage Access',
                description:
                    'See how long you spend on each app. This is the core of Focus Frame.',
                isRequired: true,
                onTap: () => AppBlockService.openUsageAccessSettings(),
              ),
              const SizedBox(height: 16),
              _PermissionTile(
                icon: Icons.notifications_rounded,
                color: AppColors.cyan,
                title: 'Notifications',
                description:
                    'Get timely nudges, session completions, and usage alerts.',
                isRequired: false,
                onTap: () => NotificationService.requestPermission(),
              ),
              const SizedBox(height: 16),
              _PermissionTile(
                icon: Icons.shield_rounded,
                color: AppColors.warning,
                title: 'Accessibility Service',
                description:
                    'Required for Aggressive Mode to block apps at the system level.',
                isRequired: false,
                onTap: () => AppBlockService.openAccessibilitySettings(),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock_rounded, color: AppColors.textSecondary, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Your data never leaves your device. No accounts, no servers.',
                        style: AppTypography.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryGlow,
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _loading ? null : _continue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2.5),
                          )
                        : Text(
                            "Let's Go!",
                            style: AppTypography.button
                                .copyWith(color: Colors.white, fontSize: 16),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String description;
  final bool isRequired;
  final VoidCallback? onTap;

  const _PermissionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    required this.isRequired,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title, style: AppTypography.h3.copyWith(fontSize: 16)),
                    if (isRequired) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.error.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Required',
                          style: AppTypography.caption.copyWith(color: AppColors.error),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(description, style: AppTypography.bodySmall),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}
