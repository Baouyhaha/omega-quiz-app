// T42 - Yeu thich (Thinh): model bo de yeu thich, dung boi MH-06, MH-07, MH-08
// thong qua FavoriteService. fromJson nhan ca dang tra ve cua GET favorites
// (ban ghi bo de day du: id, title) lan dang rut gon (examId, examTitle).
class FavoriteExam {
  final String examId;
  final String topicId;
  final String examTitle;
  final String topicName;
  final int questionCount;
  final int durationMinutes;

  const FavoriteExam({
    required this.examId,
    required this.topicId,
    required this.examTitle,
    required this.topicName,
    required this.questionCount,
    required this.durationMinutes,
  });

  factory FavoriteExam.fromJson(Map<String, dynamic> json) {
    return FavoriteExam(
      examId: json['examId'] as String? ?? json['id'] as String? ?? '',
      topicId: json['topicId'] as String? ?? '',
      examTitle:
          json['examTitle'] as String? ?? json['title'] as String? ?? '',
      topicName: json['topicName'] as String? ?? '',
      questionCount: (json['questionCount'] as num? ?? 0).toInt(),
      durationMinutes: (json['durationMinutes'] as num? ?? 0).toInt(),
    );
  }
}
