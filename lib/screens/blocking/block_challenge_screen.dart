import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/intervention_model.dart';
import '../../providers/block_provider.dart';

class BlockChallengeScreen extends ConsumerStatefulWidget {
  final String appName;
  final String packageName;

  const BlockChallengeScreen({
    super.key,
    required this.appName,
    required this.packageName,
  });

  @override
  ConsumerState<BlockChallengeScreen> createState() => _BlockChallengeScreenState();
}

class _BlockChallengeScreenState extends ConsumerState<BlockChallengeScreen>
    with SingleTickerProviderStateMixin {
  late MathChallenge _challenge;
  final TextEditingController _answerCtrl = TextEditingController();
  int _attempts = 0;
  bool _isError = false;
  bool _isSuccess = false;
  late AnimationController _shakeCtrl;
  late Animation<double> _shakeAnim;

  @override
  void initState() {
    super.initState();
    _challenge = MathChallenge.generate(0);
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _shakeCtrl, curve: Curves.elasticIn),
    );
  }

  @override
  void dispose() {
    _answerCtrl.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _check() {
    final input = int.tryParse(_answerCtrl.text.trim());
    if (input == null) {
      _triggerError();
      return;
    }
    if (input == _challenge.answer) {
      setState(() => _isSuccess = true);
      // Unblock the app after solving challenge
      Future.delayed(const Duration(milliseconds: 800), () {
        ref.read(blockProvider.notifier).unblock(widget.packageName);
        if (mounted) Navigator.pop(context);
      });
    } else {
      _attempts++;
      _challenge = MathChallenge.generate(_attempts);
      _answerCtrl.clear();
      _triggerError();
    }
  }

  void _triggerError() {
    setState(() => _isError = true);
    _shakeCtrl.forward(from: 0);
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _isError = false);
    });
  }

  String get _difficultyLabel {
    switch (_challenge.difficulty) {
      case 1:
        return '🟢 Easy';
      case 2:
        return '🟡 Medium';
      default:
        return '🔴 Hard';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              // Header
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: AppColors.dangerGradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.errorGlow,
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(Icons.lock_rounded, color: Colors.white, size: 40),
              ),
              const SizedBox(height: 24),
              Text(
                '${widget.appName} is Blocked',
                style: AppTypography.h2,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Solve the challenge below to temporarily unblock.',
                style: AppTypography.body.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _difficultyLabel,
                style: AppTypography.label.copyWith(letterSpacing: 1),
              ),
              const Spacer(),
              // Challenge card
              AnimatedBuilder(
                animation: _shakeAnim,
                builder: (_, child) => Transform.translate(
                  offset: Offset(
                    _isError ? 8 * (1 - _shakeAnim.value) * _shakeAnim.value * 10 : 0,
                    0,
                  ),
                  child: child,
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: _isSuccess
                        ? AppColors.emerald.withOpacity(0.15)
                        : _isError
                            ? AppColors.error.withOpacity(0.1)
                            : AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: _isSuccess
                          ? AppColors.emerald
                          : _isError
                              ? AppColors.error
                              : AppColors.border,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      if (_isSuccess) ...[
                        const Icon(Icons.check_circle_rounded,
                            color: AppColors.emerald, size: 48),
                        const SizedBox(height: 12),
                        Text('Correct! Unblocking...',
                            style: AppTypography.h3.copyWith(color: AppColors.emerald)),
                      ] else ...[
                        Text('What is', style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
                        const SizedBox(height: 12),
                        Text(
                          _challenge.question,
                          style: AppTypography.h1.copyWith(
                            color: AppColors.textPrimary,
                            fontSize: 36,
                          ),
                        ),
                        const SizedBox(height: 24),
                        TextField(
                          controller: _answerCtrl,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: AppTypography.h2.copyWith(color: AppColors.cyan),
                          decoration: InputDecoration(
                            hintText: 'Your answer',
                            hintStyle: AppTypography.body.copyWith(color: AppColors.textHint),
                            filled: true,
                            fillColor: AppColors.surface2,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: AppColors.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: _isError ? AppColors.error : AppColors.border,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: AppColors.primary, width: 2),
                            ),
                          ),
                          onSubmitted: (_) => _check(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (_attempts > 0) ...[
                const SizedBox(height: 12),
                Text(
                  '$_attempts incorrect ${_attempts == 1 ? "attempt" : "attempts"} — difficulty increased!',
                  style: AppTypography.caption.copyWith(color: AppColors.error),
                ),
              ],
              const Spacer(),
              if (!_isSuccess) ...[
                SizedBox(
                  width: double.infinity,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ElevatedButton(
                      onPressed: _check,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        'Submit Answer',
                        style: AppTypography.button.copyWith(color: Colors.white),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Stay Blocked',
                    style: AppTypography.button.copyWith(color: AppColors.textSecondary),
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
