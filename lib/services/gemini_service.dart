import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../models/intervention_model.dart';

class GeminiService {
  GeminiService._();

  static String _apiKey = AppConstants.geminiApiKey;

  static void updateApiKey(String key) => _apiKey = key;

  static Future<InterventionPrompt> getInterventionPrompt({
    required String appName,
    required int minutesSpent,
    InterventionMode mode = InterventionMode.normal,
  }) async {
    try {
      final url = Uri.parse(
        '${AppConstants.geminiBaseUrl}/${AppConstants.geminiModel}:generateContent?key=$_apiKey',
      );

      final modeText = mode == InterventionMode.normal ? 'gentle and encouraging' : 'firm and strict';
      final prompt = '''
You are a digital wellbeing coach. A student has been using "$appName" for $minutesSpent minutes.
Generate a $modeText intervention message to help them stop and be more productive.

Return a JSON object with these exact fields (no markdown):
{
  "emoji": "<single emoji>",
  "title": "<short title, max 5 words>",
  "body": "<motivational message, 1-2 sentences, student-friendly>",
  "type": "<one of: drinkWater, callFamily, takeBr, exercise, journal, focus>"
}
''';

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt}
                  ]
                }
              ],
              'generationConfig': {
                'temperature': 0.8,
                'maxOutputTokens': 200,
                'responseMimeType': 'application/json',
              },
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'] as String? ?? '';
        final parsed = jsonDecode(text.trim()) as Map<String, dynamic>;

        return InterventionPrompt(
          emoji: parsed['emoji'] as String? ?? '🧘',
          title: parsed['title'] as String? ?? 'Take a Break',
          body: parsed['body'] as String? ?? 'Step away and recharge!',
          type: _parseType(parsed['type'] as String? ?? 'takeBr'),
          requiresAction: false,
        );
      }
    } catch (_) {
      // Fall through to local fallback
    }

    return localFallback(minutesSpent);
  }

  static InterventionPrompt localFallback(int minutesSpent) {
    const suggestions = AppConstants.interventionSuggestions;
    final picked = suggestions[Random().nextInt(suggestions.length)];
    return InterventionPrompt(
      emoji: picked['emoji']!,
      title: picked['title']!,
      body: picked['body']!,
      type: InterventionType.takeBr,
      requiresAction: false,
    );
  }

  static InterventionType _parseType(String raw) {
    switch (raw) {
      case 'drinkWater':
        return InterventionType.drinkWater;
      case 'callFamily':
        return InterventionType.callFamily;
      case 'exercise':
        return InterventionType.exercise;
      case 'journal':
        return InterventionType.journal;
      case 'focus':
        return InterventionType.focus;
      default:
        return InterventionType.takeBr;
    }
  }

  static Future<String> getDailyInsight(int totalMinutesToday) async {
    try {
      final url = Uri.parse(
        '${AppConstants.geminiBaseUrl}/${AppConstants.geminiModel}:generateContent?key=$_apiKey',
      );

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {
                      'text':
                          'A student spent $totalMinutesToday minutes on distracting apps today. Give them one powerful, motivating sentence (under 20 words) to encourage better habits tomorrow. No quotes, no formatting.'
                    }
                  ]
                }
              ],
              'generationConfig': {'temperature': 0.9, 'maxOutputTokens': 60},
            }),
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return (data['candidates']?[0]?['content']?['parts']?[0]?['text'] as String? ?? '')
            .trim();
      }
    } catch (_) {}
    return 'Every minute reclaimed is a step toward your goals. Keep going!';
  }
}
