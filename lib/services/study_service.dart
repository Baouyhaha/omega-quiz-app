import '../models/study.dart';
import 'api_client.dart';

// StudyService — lịch sử làm bài + ôn câu sai (MH-12/MH-13), gọi qua
// ApiClient dùng chung (token theo phiên đăng nhập, có timeout và
// tự làm mới token). Đã bỏ token truyền qua constructor tối 29/11/2026.
class StudyService {
  StudyService({ApiClient? api}) : _api = api ?? ApiClient();

  final ApiClient _api;

  List<StudyQuestion> _questionList(dynamic data) {
    if (data is! List) return [];
    return data
        .map((e) => StudyQuestion.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<StudyQuestion>> getTopicQuestions(
    String topicId, {
    String? difficulty,
  }) async {
    final data = await _api.get(
      'topics/$topicId/questions',
      query: (difficulty == null || difficulty.isEmpty)
          ? null
          : {'difficulty': difficulty},
    );
    return _questionList(data);
  }

  Future<List<StudyQuestion>> getWrongQuestions() async {
    final data = await _api.get('reviews/wrong');
    return _questionList(data);
  }

  Future<void> removeWrongQuestion(String questionId) async {
    await _api.delete('reviews/wrong/$questionId');
  }

  Future<List<AttemptHistory>> getHistory() async {
    final data = await _api.get('attempts/mine');
    if (data is! List) return [];
    return data
        .map((e) => AttemptHistory.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<StudyQuestion>> getAttemptReview(String attemptId) async {
    final data = await _api.get('attempts/$attemptId/review');
    if (data is! Map<String, dynamic>) return [];
    final questions = data['questions'];
    if (questions is! List) return [];
    return questions.map((e) {
      final item = e as Map<String, dynamic>;
      return StudyQuestion(
        id: item['questionId'] as String? ?? '',
        topicId: '',
        content: item['content'] as String? ?? '',
        options: (item['options'] as List<dynamic>? ?? [])
            .map((o) => o.toString())
            .toList(),
        correctOption: item['correctOption'] as int?,
        difficulty: '',
        timeSeconds: 30,
        points: 10,
        explanation: item['explanation'] as String?,
      );
    }).toList();
  }
}
