import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../core/constants.dart';

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(settings);
  }

  static Future<void> requestPermission() async {
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
  }

  static Future<void> showSessionComplete(String taskName) async {
    const android = AndroidNotificationDetails(
      'session_complete',
      'Focus Sessions',
      channelDescription: 'Notifications for completed focus sessions',
      importance: Importance.high,
      priority: Priority.high,
      color: Color(0xFF6C63FF),
    );
    await _plugin.show(
      AppConstants.timerCompleteNotifId,
      '🎉 Session Complete!',
      'Great job! You focused on "$taskName". Take a short break.',
      const NotificationDetails(android: android),
    );
  }

  static Future<void> showUsageWarning(String appName, int minutes) async {
    const android = AndroidNotificationDetails(
      'usage_warning',
      'Usage Warnings',
      channelDescription: 'Alerts when you exceed app usage limits',
      importance: Importance.high,
      priority: Priority.high,
      color: Color(0xFFFF6B35),
    );
    await _plugin.show(
      AppConstants.usageLimitNotifId,
      '⏰ Usage Limit Reached',
      'You\'ve spent $minutes minutes on $appName today.',
      const NotificationDetails(android: android),
    );
  }

  static Future<void> showIntervention(String title, String body) async {
    const android = AndroidNotificationDetails(
      'intervention',
      'Focus Interventions',
      channelDescription: 'Smart nudges to help you stay productive',
      importance: Importance.max,
      priority: Priority.max,
      color: Color(0xFF00E5FF),
    );
    await _plugin.show(
      AppConstants.interventionNotifId,
      title,
      body,
      const NotificationDetails(android: android),
    );
  }

  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
