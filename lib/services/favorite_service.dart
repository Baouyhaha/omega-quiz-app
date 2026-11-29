// T42 - Yeu thich (Thinh): dich vu goi API yeu thich bo de cho MH-06, MH-07,
// MH-08. Endpoint theo docs/API_CONTRACT.md: GET favorites,
// POST exams/{id}/favorite, DELETE exams/{id}/favorite.
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../models/favorite.dart';

class FavoriteService {
  final String token;

  FavoriteService(this.token);

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

  dynamic _data(http.Response res) {
    final body = jsonDecode(res.body);
    if (res.statusCode >= 200 &&
        res.statusCode < 300 &&
        body['success'] == true) {
      return body['data'];
    }
    throw Exception(body['message'] ?? 'Lỗi ${res.statusCode}');
  }

  Future<List<FavoriteExam>> getFavorites() async {
    final data = _data(
      await http.get(Uri.parse('${baseUrl}favorites'), headers: _headers),
    );
    return (data as List)
        .map((e) => FavoriteExam.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<bool> isFavorite(String examId) async {
    final favs = await getFavorites();
    return favs.any((e) => e.examId == examId);
  }

  // Tra ve trang thai SAU khi bam: true = dang yeu thich, false = da bo.
  Future<bool> toggleFavorite(FavoriteExam fav) async {
    final dangCo = await isFavorite(fav.examId);
    if (dangCo) {
      _data(await http.delete(
        Uri.parse('${baseUrl}exams/${fav.examId}/favorite'),
        headers: _headers,
      ));
      return false;
    }
    _data(await http.post(
      Uri.parse('${baseUrl}exams/${fav.examId}/favorite'),
      headers: _headers,
    ));
    return true;
  }
}
