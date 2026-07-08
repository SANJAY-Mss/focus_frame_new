import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/constants.dart';
import '../../providers/settings_provider.dart';
import '../../services/storage_service.dart';
import '../../models/intervention_model.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _apiKeyCtrl;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _apiKeyCtrl = TextEditingController(text: settings.geminiApiKey);
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);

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
                    Text('Settings', style: AppTypography.h2),
                    const SizedBox(height: 28),

                    // Intervention Mode
                    Text('Intervention Mode', style: AppTypography.h3),
                    const SizedBox(height: 4),
                    Text(
                      'Choose how Focus Frame handles excessive app usage',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _ModeCard(
                            title: 'Normal',
                            emoji: '🌿',
                            description: 'Gentle nudges and suggestions',
                            gradient: AppColors.primaryGradient,
                            isSelected: settings.mode == InterventionMode.normal,
                            onTap: () => ref.read(settingsProvider.notifier).setMode(InterventionMode.normal),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ModeCard(
                            title: 'Aggressive',
                            emoji: '🛡️',
                            description: 'Hard blocks, no excuses',
                            gradient: AppColors.dangerGradient,
                            isSelected: settings.mode == InterventionMode.aggressive,
                            onTap: () => ref.read(settingsProvider.notifier).setMode(InterventionMode.aggressive),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // Daily Limit
                    Text('Default Daily App Limit', style: AppTypography.h3),
                    const SizedBox(height: 4),
                    Text(
                      'Applied to newly added apps (${settings.dailyLimitMinutes} min)',
                      style: AppTypography.bodySmall,
                    ),
                    Slider(
                      value: settings.dailyLimitMinutes.toDouble(),
                      min: 1,
                      max: 180,
                      divisions: 179,
                      label: '${settings.dailyLimitMinutes} min',
                      onChanged: (v) => ref.read(settingsProvider.notifier).setDailyLimit(v.toInt()),
                    ),
                    const SizedBox(height: 28),

                    // Downtime Schedule
                    const _SectionHeader(
                      title: 'Downtime Schedule',
                      subtitle: 'Only arm Aggressive blocks during these hours',
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _TimePickerCard(
                            label: 'Start Block',
                            hour: settings.scheduleStartHour,
                            onTap: () async {
                              final tod = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay(hour: settings.scheduleStartHour, minute: 0),
                              );
                              if (tod != null) {
                                ref.read(settingsProvider.notifier).setScheduleStartHour(tod.hour);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(Icons.arrow_forward_rounded, color: AppColors.textSecondary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TimePickerCard(
                            label: 'End Block',
                            hour: settings.scheduleEndHour,
                            onTap: () async {
                              final tod = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay(hour: settings.scheduleEndHour, minute: 0),
                              );
                              if (tod != null) {
                                ref.read(settingsProvider.notifier).setScheduleEndHour(tod.hour);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // Gemini API
                    const _SectionHeader(
                      title: 'AI Integration',
                      subtitle: 'Gemini 2.0 Flash powers smart intervention messages',
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _apiKeyCtrl,
                      style: AppTypography.body,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Gemini API Key',
                        labelStyle: AppTypography.bodySmall,
                        hintText: 'AIza...',
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.save_rounded, color: AppColors.primary),
                          onPressed: () {
                            ref.read(settingsProvider.notifier).setGeminiApiKey(_apiKeyCtrl.text.trim());
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('API key saved!', style: AppTypography.body),
                                backgroundColor: AppColors.surface2,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Using model: ${AppConstants.geminiModel}  (Free Tier)',
                              style: AppTypography.caption.copyWith(color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Notifications
                    const _SectionHeader(title: 'Preferences'),
                    const SizedBox(height: 12),
                    _ToggleTile(
                      icon: Icons.notifications_rounded,
                      color: AppColors.cyan,
                      title: 'Notifications',
                      subtitle: 'Session completions and usage alerts',
                      value: settings.notificationsEnabled,
                      onChanged: (v) => ref.read(settingsProvider.notifier).toggleNotifications(v),
                    ),
                    const SizedBox(height: 10),
                    _ToggleTile(
                      icon: Icons.vibration_rounded,
                      color: AppColors.amber,
                      title: 'Haptic Feedback',
                      subtitle: 'Vibration on session complete',
                      value: settings.hapticEnabled,
                      onChanged: (v) => ref.read(settingsProvider.notifier).toggleHaptic(v),
                    ),
                    const SizedBox(height: 28),

                    // Danger zone
                    Text('Danger Zone', style: AppTypography.h3.copyWith(color: AppColors.error)),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => _confirmReset(context),
                      icon: const Icon(Icons.delete_forever_rounded),
                      label: const Text('Reset All Data'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Reset All Data?', style: AppTypography.h3.copyWith(color: AppColors.error)),
        content: Text(
          'This will delete all focus sessions and usage history. App limits will be kept.',
          style: AppTypography.body.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: AppTypography.button.copyWith(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () async {
              final scaffoldCtx = ScaffoldMessenger.of(context);
              final navCtx = Navigator.of(ctx);
              await StorageService.clearAllData();
              navCtx.pop();
              if (mounted) {
                scaffoldCtx.showSnackBar(
                  SnackBar(
                    content: Text('All data reset.', style: AppTypography.body),
                    backgroundColor: AppColors.surface2,
                  ),
                );
              }
            },
            child: Text('Reset', style: AppTypography.button.copyWith(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String title;
  final String emoji;
  final String description;
  final LinearGradient gradient;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeCard({
    required this.title,
    required this.emoji,
    required this.description,
    required this.gradient,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: isSelected ? gradient : null,
          color: isSelected ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : AppColors.border,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: gradient.colors.first.withOpacity(0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(height: 8),
            Text(
              title,
              style: AppTypography.h3.copyWith(
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: AppTypography.caption.copyWith(
                color: isSelected
                    ? Colors.white.withOpacity(0.8)
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  const _SectionHeader({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.h3),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: AppTypography.bodySmall),
        ],
      ],
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.body.copyWith(fontWeight: FontWeight.w500)),
                Text(subtitle, style: AppTypography.caption),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _TimePickerCard extends StatelessWidget {
  final String label;
  final int hour;
  final VoidCallback onTap;

  const _TimePickerCard({
    required this.label,
    required this.hour,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Format hour
    final isPM = hour >= 12;
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final amPm = isPM ? "PM" : "AM";
    final timeString = hour == 24 ? "All Day" : "$displayHour:00 $amPm";

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(label, style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Text(timeString, style: AppTypography.body.copyWith(fontWeight: FontWeight.w600, color: AppColors.primary)),
          ],
        ),
      ),
    );
  }
}
