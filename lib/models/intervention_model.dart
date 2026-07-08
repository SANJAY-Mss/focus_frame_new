enum InterventionType { drinkWater, callFamily, takeBr, mathProblem, exercise, journal, focus }

enum InterventionMode { normal, aggressive }

class InterventionPrompt {
  final String emoji;
  final String title;
  final String body;
  final InterventionType type;
  final String? mathQuestion;
  final int? mathAnswer;
  final bool requiresAction;

  const InterventionPrompt({
    required this.emoji,
    required this.title,
    required this.body,
    required this.type,
    this.mathQuestion,
    this.mathAnswer,
    this.requiresAction = false,
  });

  bool get hasMathChallenge => mathQuestion != null && mathAnswer != null;
}

class MathChallenge {
  final String question;
  final int answer;
  final int difficulty; // 1=easy, 2=medium, 3=hard

  const MathChallenge({
    required this.question,
    required this.answer,
    required this.difficulty,
  });

  static MathChallenge generate(int attemptNumber) {
    final level = (attemptNumber ~/ 2).clamp(1, 3);
    switch (level) {
      case 1:
        final a = 3 + (attemptNumber % 7);
        final b = 4 + (attemptNumber % 9);
        return MathChallenge(
          question: '$a × $b = ?',
          answer: a * b,
          difficulty: 1,
        );
      case 2:
        final a = 12 + (attemptNumber % 20);
        final b = 7 + (attemptNumber % 13);
        return MathChallenge(
          question: '$a × $b = ?',
          answer: a * b,
          difficulty: 2,
        );
      default:
        final a = 15 + (attemptNumber % 30);
        final b = 13 + (attemptNumber % 17);
        final c = 3 + (attemptNumber % 7);
        return MathChallenge(
          question: '($a × $b) − $c = ?',
          answer: (a * b) - c,
          difficulty: 3,
        );
    }
  }
}
