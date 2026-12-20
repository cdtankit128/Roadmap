class RecallCard {
  final String id;
  final String? taskId; // Link to roadmap task ID
  final String deck;     // 'frontend', 'backend', 'devops', 'general'
  final String question;
  final String answer;
  final String? codeSnippet; // Optional code snippet formatted monospaced

  // SM-2 algorithm state fields
  int repetitions;
  int intervalDays;
  double easeFactor;
  DateTime nextReviewDate;

  RecallCard({
    required this.id,
    this.taskId,
    required this.deck,
    required this.question,
    required this.answer,
    this.codeSnippet,
    this.repetitions = 0,
    this.intervalDays = 0,
    this.easeFactor = 2.5,
    DateTime? nextReviewDate,
  }) : nextReviewDate = nextReviewDate ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'repetitions': repetitions,
        'intervalDays': intervalDays,
        'easeFactor': easeFactor,
        'nextReviewDate': nextReviewDate.toIso8601String(),
      };

  factory RecallCard.fromJson(Map<String, dynamic> json, RecallCard template) {
    return RecallCard(
      id: template.id,
      taskId: template.taskId,
      deck: template.deck,
      question: template.question,
      answer: template.answer,
      codeSnippet: template.codeSnippet,
      repetitions: json['repetitions'] ?? 0,
      intervalDays: json['intervalDays'] ?? 0,
      easeFactor: (json['easeFactor'] as num?)?.toDouble() ?? 2.5,
      nextReviewDate: json['nextReviewDate'] != null
          ? DateTime.parse(json['nextReviewDate'])
          : DateTime.now(),
    );
  }
}
