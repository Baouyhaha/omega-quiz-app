class StudyQuestion {
  final String id;
  final String topicId;
  final String content;
  final List<String> options;
  final int? correctOption;
  final int? selectedOption;
  final String difficulty;
  final int timeSeconds;
  final int points;
  final String? hint;
  final String? explanation;
  final String? source;

  const StudyQuestion({
    required this.id,
    required this.topicId,
    required this.content,
    required this.options,
    this.correctOption,
    this.selectedOption,
    required this.difficulty,
    required this.timeSeconds,
    required this.points,
    this.hint,
    this.explanation,
    this.source,
  });

  factory StudyQuestion.fromJson(Map<String, dynamic> json) {
    return StudyQuestion(
      id: json['id'] as String? ?? '',
      topicId: json['topicId'] as String? ?? '',
      content: json['content'] as String? ?? '',
      options: (json['options'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      correctOption: json['correctOption'] as int?,
      selectedOption: json['selectedOption'] as int?,
      difficulty: json['difficulty'] as String? ?? '',
      timeSeconds: json['timeSeconds'] as int? ?? 30,
      points: json['points'] as int? ?? 10,
      hint: json['hint'] as String?,
      explanation: json['explanation'] as String?,
      source: json['source'] as String?,
    );
  }

  StudyQuestion copyWith({int? selectedOption}) {
    return StudyQuestion(
      id: id,
      topicId: topicId,
      content: content,
      options: options,
      correctOption: correctOption,
      selectedOption: selectedOption ?? this.selectedOption,
      difficulty: difficulty,
      timeSeconds: timeSeconds,
      points: points,
      hint: hint,
      explanation: explanation,
      source: source,
    );
  }

  bool get hasAnswer => correctOption != null;

  String get difficultyLabel {
    if (difficulty == 'easy') return 'Dễ';
    if (difficulty == 'medium') return 'Trung bình';
    if (difficulty == 'hard') return 'Khó';
    return difficulty;
  }

  String get correctLetter {
    if (correctOption == null) return '';
    return 'ABCD'[correctOption!];
  }

  String get selectedLetter {
    if (selectedOption == null) return '';
    return 'ABCD'[selectedOption!];
  }
}

class AttemptHistory {
  final String id;
  final String? examId;
  final String? examTitle;
  final String? topicId;
  final String? topicName;
  final double? score;
  final int? correctCount;
  final int totalQuestions;
  final double? percent;
  final int? durationSeconds;
  final String? submittedAt;

  const AttemptHistory({
    required this.id,
    this.examId,
    this.examTitle,
    this.topicId,
    this.topicName,
    this.score,
    this.correctCount,
    this.totalQuestions = 0,
    this.percent,
    this.durationSeconds,
    this.submittedAt,
  });

  factory AttemptHistory.fromJson(Map<String, dynamic> json) {
    return AttemptHistory(
      id: json['id'] as String? ?? '',
      examId: json['examId'] as String?,
      examTitle: json['examTitle'] as String?,
      topicId: json['topicId'] as String?,
      topicName: json['topicName'] as String?,
      score: (json['score'] as num?)?.toDouble(),
      correctCount: json['correctCount'] as int?,
      totalQuestions: json['totalQuestions'] as int? ?? 0,
      percent: (json['percent'] as num?)?.toDouble(),
      durationSeconds: json['durationSeconds'] as int?,
      submittedAt: json['submittedAt'] as String?,
    );
  }
}
