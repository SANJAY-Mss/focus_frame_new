class AppConstants {
  AppConstants._();

  static const String appName = 'Focus Frame';
  static const String geminiApiKey = 'AIzaSyAZbMp5z4p03LVTmdHbP387E1PSDYX2JXM';
  static const String geminiModel = 'gemini-2.0-flash';
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  // Hive box names
  static const String sessionsBox = 'sessions_box';
  static const String blockedAppsBox = 'blocked_apps_box';
  static const String settingsBox = 'settings_box';
  static const String usageBox = 'usage_box';

  // Settings keys
  static const String keyOnboardingDone = 'onboarding_done';
  static const String keyInterventionMode = 'intervention_mode';
  static const String keyDailyLimitMinutes = 'daily_limit_minutes';
  static const String keyGeminiApiKey = 'gemini_api_key';
  static const String keyStreakCount = 'streak_count';
  static const String keyLastFocusDate = 'last_focus_date';

  // Default values
  static const int defaultDailyLimitMinutes = 60;
  static const int defaultPomodoroDurationMinutes = 25;
  static const int graceAfterInterventionMinutes = 10;

  // Notification IDs
  static const int timerCompleteNotifId = 1;
  static const int usageLimitNotifId = 2;
  static const int interventionNotifId = 3;

  // Distraction thresholds
  static const List<String> commonDistractingApps = [
    'com.instagram.android',
    'com.whatsapp',
    'com.facebook.katana',
    'com.google.android.youtube',
    'com.twitter.android',
    'com.snapchat.android',
    'com.zhiliaoapp.musically', // TikTok
    'com.garena.game.freefire',
    'com.activision.callofduty.shooter',
    'com.reddit.frontpage',
    'com.pinterest',
    'com.linkedin.android',
  ];

  // Intervention suggestions (Normal Mode fallback)
  static const List<Map<String, String>> interventionSuggestions = [
    {
      'emoji': '💧',
      'title': 'Hydration Break',
      'body': 'You\'ve been scrolling for a while. Step away and drink a full glass of water!',
    },
    {
      'emoji': '📞',
      'title': 'Call Someone You Care About',
      'body': 'Real connections matter more than the feed. Give a friend or family member a call!',
    },
    {
      'emoji': '🚶',
      'title': 'Get Moving',
      'body': 'Stand up, stretch, or take a 2-minute walk. Your body will thank you.',
    },
    {
      'emoji': '📚',
      'title': 'Back to the Books',
      'body': 'You\'re smart! There\'s a chapter waiting for you. Every minute counts.',
    },
    {
      'emoji': '😮‍💨',
      'title': 'Breathe',
      'body': 'Take 5 deep breaths. In for 4 counts, hold for 4, out for 4. Reset your mind.',
    },
    {
      'emoji': '✏️',
      'title': 'Jot Something Down',
      'body': 'Write down ONE goal for today. Make it specific. Now go do it.',
    },
    {
      'emoji': '🎯',
      'title': 'Focus Time!',
      'body': 'Set a 25-minute timer and tackle your most important task. You\'ve got this!',
    },
  ];
}
