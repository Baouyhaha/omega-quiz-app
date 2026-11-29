// T42 - Yeu thich: dich vu goi API yeu thich bo de cho MH-06, MH-07,
// MH-08. Endpoint theo docs/API_CONTRACT.md: GET favorites,
// POST exams/{id}/favorite, DELETE exams/{id}/favorite.
// Goi qua ApiClient dung chung (token theo phien dang nhap, co
// timeout va tu lam moi token) — da bo token qua constructor 29/11.
import '../models/favorite.dart';
import 'api_client.dart';

class FavoriteService {
  FavoriteService({ApiClient? api}) : _api = api ?? ApiClient();

  final ApiClient _api;

  Future<List<FavoriteExam>> getFavorites() async {
    final data = await _api.get('favorites');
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
      await _api.delete('exams/${fav.examId}/favorite');
      return false;
    }
    await _api.post('exams/${fav.examId}/favorite');
    return true;
  }
}
