// Session — nơi giữ token đăng nhập hiện tại cho toàn app (T14).
// Sau khi đăng nhập Google, Firebase ID token được lưu ở đây và
// ApiClient tự lấy ra gửi kèm mọi request. Chưa đăng nhập thì
// token = null và ApiClient dùng token dev như trước.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class Session {
  static String? _token;
  static Map<String, dynamic>? _profile;

  static String? get token => _token;
  static Map<String, dynamic>? get profile => _profile;
  static bool get daDangNhap => _token != null;

  /// Tài khoản hiện tại có phải Admin nền tảng không (điểm vào
  /// "Quản trị nền tảng" ở MH-03 chỉ hiện khi đúng). Hồ sơ thật lấy
  /// role từ API; phiên dev bằng token "dev:admin" (tài khoản mẫu
  /// Admin) cũng tính là Admin để kiểm thử được điểm vào.
  static bool get laAdmin =>
      _profile?['role'] == 'ADMIN' || _token == 'dev:admin';

  /// Nạp lại phiên đăng nhập đã lưu (gọi lúc mở app trong main()).
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('session_token');
    final raw = prefs.getString('session_profile');
    if (raw != null) {
      _profile = jsonDecode(raw) as Map<String, dynamic>;
    }
  }

  /// Lưu phiên sau khi API /auth/login trả hồ sơ về.
  static Future<void> save({
    required String token,
    required Map<String, dynamic> profile,
  }) async {
    _token = token;
    _profile = profile;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session_token', token);
    await prefs.setString('session_profile', jsonEncode(profile));
  }

  /// Cập nhật riêng token khi Firebase cấp token mới (token cũ hết
  /// hạn sau 1 giờ) — giữ nguyên hồ sơ đã lưu.
  static Future<void> capNhatToken(String tokenMoi) async {
    _token = tokenMoi;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session_token', tokenMoi);
  }

  /// Cập nhật hồ sơ sau khi sửa thông tin (PATCH /me) — giữ nguyên
  /// token, chỉ thay hồ sơ trong bộ nhớ và bản đã lưu trong máy.
  static Future<void> capNhatHoSo(Map<String, dynamic> profile) async {
    _profile = profile;
    if (_token != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('session_profile', jsonEncode(profile));
    }
  }

  /// Vào chế độ kiểm thử bằng token dev (chỉ trong phiên chạy này,
  /// không lưu xuống máy để không lẫn với phiên đăng nhập thật).
  static void useDevToken(String uid) {
    _token = 'dev:$uid';
    _profile = null;
  }

  /// Xóa phiên (đăng xuất).
  static Future<void> clear() async {
    _token = null;
    _profile = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('session_token');
    await prefs.remove('session_profile');
  }
}
