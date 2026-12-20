class QuizAnswer {
  final String correct;
  final String explanation;
  final String interviewTip;
  final String realWorldUsage;

  const QuizAnswer({
    required this.correct,
    required this.explanation,
    required this.interviewTip,
    required this.realWorldUsage,
  });
}

class QuizCard {
  final String id;
  final String cardNumber;
  final String cardType;
  final String topic;
  final String title;
  final String question;
  final List<String> options;
  final int thinkingTime;
  final QuizAnswer answer;
  final String difficulty;
  final List<String> tags;
  final String nextAction;

  const QuizCard({
    required this.id,
    required this.cardNumber,
    required this.cardType,
    required this.topic,
    required this.title,
    required this.question,
    required this.options,
    required this.thinkingTime,
    required this.answer,
    required this.difficulty,
    required this.tags,
    required this.nextAction,
  });
}
