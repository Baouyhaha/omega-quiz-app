import '../models/topic.dart';
import 'api_client.dart';

// TopicService — gọi API chủ đề/bộ đề qua ApiClient dùng chung:
// token tự lấy từ phiên đăng nhập (Session), có timeout 15 giây và
// tự làm mới token khi hết hạn. Trước đây service giữ một token
// truyền qua constructor — token bị "đóng băng" lúc mở màn, hết hạn
// là lỗi tại chỗ, lại dễ truyền nhầm tài khoản (vụ khung truyền
// dev:thinh). Đã chuyển sang ApiClient tối 29/11/2026.
class TopicService {
  TopicService({ApiClient? api}) : _api = api ?? ApiClient();

  final ApiClient _api;

  Future<List<Topic>> getMine() async {
    final data = await _api.get('topics/mine');
    return (data as List)
        .map((e) => Topic.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Topic>> getPublic({String query = ''}) async {
    final data = await _api.get(
      'topics/public',
      query: query.isEmpty ? null : {'q': query},
    );
    return (data['items'] as List)
        .map((e) => Topic.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Topic> createTopic({
    required String name,
    required String description,
    required bool isPublic,
  }) async {
    final data = await _api.post('topics', {
      'name': name.trim(),
      'description': description.trim(),
      'visibility': isPublic ? 'PUBLIC' : 'PRIVATE',
    });
    return Topic.fromJson(data as Map<String, dynamic>);
  }

  Future<Topic> updateTopic({
    required String id,
    required String name,
    required String description,
    required bool isPublic,
  }) async {
    final data = await _api.patch('topics/$id', {
      'name': name.trim(),
      'description': description.trim(),
      'visibility': isPublic ? 'PUBLIC' : 'PRIVATE',
    });
    return Topic.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteTopic(String id) async {
    await _api.delete('topics/$id');
  }

  Future<List<TopicExam>> getExams(String topicId) async {
    final data = await _api.get('topics/$topicId/exams');
    return (data as List)
        .map((e) => TopicExam.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Topic> getTopic(String topicId) async {
    final data = await _api.get('topics/$topicId');
    return Topic.fromJson(data as Map<String, dynamic>);
  }

  Future<TopicExam> getExam(String examId) async {
    final data = await _api.get('exams/$examId');
    return TopicExam.fromJson(data as Map<String, dynamic>);
  }

  Future<Map<String, int>> getDoneAttempts() async {
    final data = await _api.get('attempts/mine');
    final counts = <String, int>{};
    for (final e in data as List) {
      final examId = (e as Map<String, dynamic>)['examId'] as String?;
      if (examId != null) {
        counts[examId] = (counts[examId] ?? 0) + 1;
      }
    }
    return counts;
  }

  Future<int> getDifficultyCount(String topicId) async {
    final data = await _api.get('topics/$topicId/questions');
    final levels = <String>{};
    for (final e in data as List) {
      final d = (e as Map<String, dynamic>)['difficulty'] as String?;
      if (d != null && d.isNotEmpty) levels.add(d);
    }
    return levels.length;
  }

  Future<String> startAttempt(String examId, {String? pin}) async {
    final data = await _api.post(
      'exams/$examId/attempts',
      pin == null ? <String, dynamic>{} : {'pin': pin},
    );
    return (data as Map<String, dynamic>)['attemptId'] as String;
  }

  Future<TopicExam> createExamRandom({
    required String topicId,
    required String title,
  }) async {
    final data = await _api.post('topics/$topicId/exams', {
      'title': title.trim(),
      'mode': 'RANDOM',
      'counts': {'easy': 2, 'medium': 2, 'hard': 1},
    });
    return TopicExam.fromJson(data as Map<String, dynamic>);
  }

  // Thanh vien cua chu de (MH-21, chi chu so huu): danh sach,
  // moi qua email, xoa thanh vien.
  Future<List<Map<String, dynamic>>> getMembers(String topicId) async {
    final data = await _api.get('topics/$topicId/members');
    return (data as List)
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  Future<void> inviteMembers(String topicId, List<String> emails) async {
    await _api.post('topics/$topicId/invitations', {'emails': emails});
  }

  Future<void> removeMember(String topicId, String userId) async {
    await _api.delete('topics/$topicId/members/$userId');
  }

  Future<Map<String, dynamic>> joinTopic(String topicId) async {
    final data = await _api.post('topics/$topicId/join');
    return data as Map<String, dynamic>;
  }
}
