import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../providers/intervention_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/block_provider.dart';
import '../../models/intervention_model.dart';

class InterventionScreen extends ConsumerStatefulWidget {
  final VoidCallback onDismiss;

  const InterventionScreen({super.key, required this.onDismiss});

  @override
  ConsumerState<InterventionScreen> createState() => _InterventionScreenState();
}

class _InterventionScreenState extends ConsumerState<InterventionScreen>
    with TickerProviderStateMixin {
  late AnimationController _breathCtrl;
  late Animation<double> _breathAnim;
  late AnimationController _slideCtrl;
  late Animation<Offset> _slideAnim;
  late Animation<double> _fadeAnim;

  // Task confirmation state
  bool _taskMarkedDone = false;

  // Countdown before user can go back (if they haven't marked done)
  Timer? _countdownTimer;
  int _secondsLeft = 60;

  @override
  void initState() {
    super.initState();

    _breathCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 3))
      ..repeat(reverse: true);
    _breathAnim = Tween<double>(begin: 0.9, end: 1.1)
        .animate(CurvedAnimation(parent: _breathCtrl, curve: Curves.easeInOut));

    _slideCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500))
      ..forward();
    _slideAnim = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));
    _fadeAnim = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeIn));

    // Start 60-second countdown — after which they can dismiss without completing
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        if (_secondsLeft > 0) {
          _secondsLeft--;
        } else {
          t.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    _slideCtrl.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _dismiss() async {
    await _slideCtrl.reverse();
    widget.onDismiss();
  }

  void _markDone() {
    ref.read(interventionProvider.notifier).markTaskDone();
    setState(() => _taskMarkedDone = true);
    // Auto-dismiss 2 seconds after marking done
    Future.delayed(const Duration(seconds: 2), _dismiss);
  }

  void _blockForDay() {
    final ivState = ref.read(interventionProvider);
    if (ivState.targetApp != null) {
      final blocks = ref.read(blockProvider).blockedApps;
      for (final b in blocks.where((b) => b.appName == ivState.targetApp)) {
        ref.read(blockProvider.notifier).blockUntilMidnight(b.packageName);
      }
    }
    ref.read(interventionProvider.notifier).forceClose();
  }

  @override
  Widget build(BuildContext context) {
    final intervention = ref.watch(interventionProvider);
    final settings = ref.watch(settingsProvider);
    final isAggressive = settings.mode == InterventionMode.aggressive;

    final canDismissWithoutTask = _secondsLeft <= 0;

    return FadeTransition(
      opacity: _fadeAnim,
      child: Container(
        color: Colors.black.withOpacity(0.92),
        child: SlideTransition(
          position: _slideAnim,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  // ── Top bar ──────────────────────────────────────
                  Row(
                    children: [
                      // Mode badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: isAggressive
                              ? AppColors.dangerGradient
                              : AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isAggressive ? '🛡️ Aggressive' : '🌿 Normal Mode',
                          style: AppTypography.label.copyWith(color: Colors.white),
                        ),
                      ),
                      const Spacer(),
                      // Countdown or checkmark
                      if (_taskMarkedDone)
                        const Icon(Icons.check_circle_rounded, color: Colors.green, size: 28)
                      else if (canDismissWithoutTask)
                        TextButton(
                          onPressed: _dismiss,
                          child: Text(
                            'Skip',
                            style: AppTypography.body.copyWith(color: AppColors.textHint),
                          ),
                        )
                      else
                        _CountdownPill(seconds: _secondsLeft),
                    ],
                  ),
                  const Spacer(),

                  // ── Breathing orb ─────────────────────────────────
                  AnimatedBuilder(
                    animation: _breathAnim,
                    builder: (_, __) => Transform.scale(
                      scale: _breathAnim.value,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [
                            AppColors.primary.withOpacity(0.5),
                            AppColors.primary.withOpacity(0.0),
                          ]),
                        ),
                        child: Center(
                          child: Container(
                            width: 90,
                            height: 90,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: AppColors.primaryGradient,
                            ),
                            child: Center(
                              child: intervention.isLoadingPrompt
                                  ? const CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2)
                                  : Text(
                                      _taskMarkedDone
                                          ? '✅'
                                          : (intervention.prompt?.emoji ?? '💆'),
                                      style: const TextStyle(fontSize: 38),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ── Title ─────────────────────────────────────────
                  Text(
                    _taskMarkedDone
                        ? 'Brilliant! Task complete 🎉'
                        : intervention.isLoadingPrompt
                            ? 'Generating your task...'
                            : (intervention.prompt?.title ?? 'Time for a Break!'),
                    style: AppTypography.h2,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),

                  // ── Body task ─────────────────────────────────────
                  if (!intervention.isLoadingPrompt)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: _taskMarkedDone
                                ? Colors.green.withOpacity(0.5)
                                : AppColors.primary.withOpacity(0.3)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _taskMarkedDone
                                ? 'You did it! Taking small breaks makes you more productive.'
                                : (intervention.prompt?.body ?? 'Step away and recharge!'),
                            style: AppTypography.bodyLarge.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.6,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (intervention.targetApp != null && !_taskMarkedDone) ...[
                            const SizedBox(height: 12),
                            Text(
                              '⏱ ${intervention.minutesOnApp} min on ${intervention.targetApp} today',
                              style:
                                  AppTypography.caption.copyWith(color: AppColors.textHint),
                            ),
                          ],
                        ],
                      ),
                    ),

                  const Spacer(),

                  // ── Action buttons ────────────────────────────────
                  if (!_taskMarkedDone) ...[
                    // PRIMARY: Mark task done
                    SizedBox(
                      width: double.infinity,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.4),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ElevatedButton.icon(
                          onPressed: _markDone,
                          icon: const Icon(Icons.check_circle_outline_rounded,
                              color: Colors.white, size: 22),
                          label: Text(
                            '✅ I did the task!',
                            style: AppTypography.button.copyWith(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Aggressive: block for day
                    if (isAggressive)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _blockForDay,
                          icon: const Icon(Icons.block_rounded,
                              color: AppColors.error, size: 18),
                          label: Text(
                            'Block this app for today',
                            style: AppTypography.button.copyWith(color: AppColors.error),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.error),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ),

                    // After 60s: allow skip
                    if (canDismissWithoutTask && !isAggressive) ...[
                      const SizedBox(height: 4),
                      Text(
                        'You can skip — but try the task first!',
                        style: AppTypography.caption.copyWith(color: AppColors.textHint),
                      ),
                    ],
                  ],
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small pill showing seconds until the user can skip
class _CountdownPill extends StatelessWidget {
  final int seconds;
  const _CountdownPill({required this.seconds});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_clock_rounded, size: 14, color: AppColors.textHint),
          const SizedBox(width: 6),
          Text(
            'Skip in ${seconds}s',
            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
