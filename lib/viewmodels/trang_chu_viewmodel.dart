// TrangChuViewModel — dữ liệu trang chủ MH-02 (T40).
// Gọi API khi mở trang chủ: topics/mine, topics/public và
// invitations/mine (tải độc lập để tự đồng bộ lời mời).
// Bộ đề mới: lấy bộ đề của từng chủ đề công khai rồi gộp lại, lấy tối đa 5.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/exam.dart';
import '../models/topic.dart';
import '../services/api_client.dart';
import '../services/app_sync.dart';

class TrangChuViewModel extends ChangeNotifier {
  TrangChuViewModel({ApiClient? api}) : _api = api ?? ApiClient() {
    // Dữ liệu dùng chung đổi (vd vừa đăng ký gói ở MH-28) thì
    // trang chủ tự tải lại — không cần chuyển tab hay mở lại app.
    _syncSub = AppSync.instance.onDataChanged.listen((_) => taiTrangChu());
  }

  final ApiClient _api;
  StreamSubscription<void>? _syncSub;

  @override
  void dispose() {
    _syncSub?.cancel();
    super.dispose();
  }

  bool dangTai = true;
  String? loi;
  List<Topic> chuDeCuaToi = [];
  List<Topic> chuDeCongKhai = [];
  List<Map<String, dynamic>> loiMoiCho = [];

  /// Gói thuê hiện tại từ GET /me/subscription — banner trang
  /// chủ đọc từ đây để gói vừa mua hiện đúng ngay.
  Map<String, dynamic>? goiHienTai;

  Future<void> taiTrangChu() async {
    dangTai = true;
    loi = null;
    notifyListeners();
    try {
      // Chủ đề của tôi + chủ đề công khai: gọi song song.
      final results = await Future.wait([
        _api.get('topics/mine'),
        _api.get('topics/public', query: {'limit': '20'}),
      ]);
      chuDeCuaToi = (results[0] as List)
          .map((e) => Topic.fromJson(e as Map<String, dynamic>))
          .toList();
      final pageCongKhai = results[1] as Map<String, dynamic>;
      chuDeCongKhai = (pageCongKhai['items'] as List)
          .map((e) => Topic.fromJson(e as Map<String, dynamic>))
          .toList();
    } on ApiException catch (e) {
      loi = e.message;
    } catch (_) {
      loi = 'Không tải được trang chủ. Kiểm tra API local đã chạy chưa.';
    }
    // Lời mời tải độc lập: lỗi ở phần lời mời không làm sập cả
    // trang chủ, và ngược lại (trước đây gộp chung một Future.wait
    // nên một API lỗi là mất cả thẻ lời mời).
    await taiLoiMoi();
    await taiGoi();
    dangTai = false;
    notifyListeners();
  }

  /// Tải riêng lời mời đang chờ — gọi khi mở trang chủ, khi quay
  /// lại tab Trang chủ và sau khi tham gia/từ chối (tự đồng bộ).
  Future<void> taiLoiMoi() async {
    try {
      final data = await _api.get('invitations/mine');
      loiMoiCho = (data as List).cast<Map<String, dynamic>>();
      notifyListeners();
    } catch (_) {
      // Giữ danh sách cũ nếu tải lại thất bại.
    }
  }

  /// Chấp nhận lời mời: gọi POST invitations/{id}/accept rồi tải lại trang chủ
  /// (lời mời biến mất khỏi danh sách chờ, chủ đề xuất hiện ở "Chủ đề của tôi").
  Future<void> chapNhanLoiMoi(String invitationId) async {
    await _api.post('invitations/$invitationId/accept');
    await taiTrangChu();
  }

  /// Tải riêng gói thuê hiện tại — độc lập như lời mời, lỗi
  /// phần này không làm sập trang chủ.
  Future<void> taiGoi() async {
    try {
      final data = await _api.get('me/subscription');
      goiHienTai = data as Map<String, dynamic>;
      notifyListeners();
    } catch (_) {
      // Giữ dữ liệu cũ nếu tải lại thất bại.
    }
  }

  /// Từ chối lời mời: gọi POST invitations/{id}/decline rồi tải
  /// lại trang chủ (thẻ lời mời biến mất hẳn, không chỉ ẩn tạm).
  Future<void> tuChoiLoiMoi(String invitationId) async {
    await _api.post('invitations/$invitationId/decline');
    await taiTrangChu();
  }

  /// Lấy chi tiết 1 bộ đề để mở MH-08.
  Future<Exam> layChiTietBoDe(String examId) async {
    final data = await _api.get('exams/$examId') as Map<String, dynamic>;
    return Exam.fromJson(data);
  }
}
