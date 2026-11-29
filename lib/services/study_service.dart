import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../models/study.dart';

class StudyService {
  final String token;

  StudyService(this.token);

  Map<String, String> get _headers {
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  Map<String, dynamic> _unwrap(String body) {
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    if (decoded['success'] != true) {
      throw Exception(decoded['message'] ?? 'Lỗi máy chủ');
    }
    return decoded;
  }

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
    var url = '${baseUrl}topics/$topicId/questions';
    if (difficulty != null && difficulty.isNotEmpty) {
      url += '?difficulty=$difficulty';
    }
    final res = await http.get(Uri.parse(url), headers: _headers);
    final decoded = _unwrap(res.body);
    return _questionList(decoded['data']);
  }

  Future<List<StudyQuestion>> getWrongQuestions() async {
    final res = await http.get(
      Uri.parse('${baseUrl}reviews/wrong'),
      headers: _headers,
    );
    final decoded = _unwrap(res.body);
    return _questionList(decoded['data']);
  }

  Future<void> removeWrongQuestion(String questionId) async {
    final res = await http.delete(
      Uri.parse('${baseUrl}reviews/wrong/$questionId'),
      headers: _headers,
    );
    _unwrap(res.body);
  }

  Future<List<AttemptHistory>> getHistory() async {
    final res = await http.get(
      Uri.parse('${baseUrl}attempts/mine'),
      headers: _headers,
    );
    final decoded = _unwrap(res.body);
    final data = decoded['data'];
    if (data is! List) return [];
    return data
        .map((e) => AttemptHistory.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<StudyQuestion>> getAttemptReview(String attemptId) async {
    final res = await http.get(
      Uri.parse('${baseUrl}attempts/$attemptId/review'),
      headers: _headers,
    );
    final decoded = _unwrap(res.body);
    final data = decoded['data'];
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
