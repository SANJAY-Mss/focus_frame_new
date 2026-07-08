import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/intervention_model.dart';
import '../services/gemini_service.dart';
import 'settings_provider.dart';

class InterventionState {
  final bool isShowing;
  final InterventionPrompt? prompt;
  final bool isLoadingPrompt;
  final int skipCount;
  final String? targetApp;
  final int minutesOnApp;
  final bool taskCompleted;

  const InterventionState({
    this.isShowing = false,
    this.prompt,
    this.isLoadingPrompt = false,
    this.skipCount = 0,
    this.targetApp,
    this.minutesOnApp = 0,
    this.taskCompleted = false,
  });

  InterventionState copyWith({
    bool? isShowing,
    InterventionPrompt? prompt,
    bool? isLoadingPrompt,
    int? skipCount,
    String? targetApp,
    int? minutesOnApp,
    bool? taskCompleted,
  }) {
    return InterventionState(
      isShowing: isShowing ?? this.isShowing,
      prompt: prompt ?? this.prompt,
      isLoadingPrompt: isLoadingPrompt ?? this.isLoadingPrompt,
      skipCount: skipCount ?? this.skipCount,
      targetApp: targetApp ?? this.targetApp,
      minutesOnApp: minutesOnApp ?? this.minutesOnApp,
      taskCompleted: taskCompleted ?? this.taskCompleted,
    );
  }
}

class InterventionNotifier extends StateNotifier<InterventionState> {
  final Ref _ref;

  InterventionNotifier(this._ref) : super(const InterventionState());

  Future<void> trigger({
    required String appName,
    required int minutesOnApp,
  }) async {
    final settings = _ref.read(settingsProvider);

    // Update Gemini with the user's saved API key (if they set one)
    if (settings.geminiApiKey.isNotEmpty) {
      GeminiService.updateApiKey(settings.geminiApiKey);
    }

    // Show immediately with a local fallback — don't make the user wait
    final localFallback = GeminiService.localFallback(minutesOnApp);
    state = state.copyWith(
      isShowing: true,
      isLoadingPrompt: false,
      prompt: localFallback,
      targetApp: appName,
      minutesOnApp: minutesOnApp,
    );

    // Fetch AI prompt in background — update if successful
    final aiPrompt = await GeminiService.getInterventionPrompt(
      appName: appName,
      minutesSpent: minutesOnApp,
      mode: settings.mode,
    );
    if (state.isShowing) {
      state = state.copyWith(isLoadingPrompt: false, prompt: aiPrompt);
    }
  }

  void dismiss() {
    state = state.copyWith(
      isShowing: false,
      skipCount: state.skipCount + 1,
      taskCompleted: false,
    );
  }

  void markTaskDone() {
    state = state.copyWith(taskCompleted: true);
  }

  void forceClose() {
    state = const InterventionState();
  }
}

final interventionProvider =
    StateNotifierProvider<InterventionNotifier, InterventionState>(
  (ref) => InterventionNotifier(ref),
);
