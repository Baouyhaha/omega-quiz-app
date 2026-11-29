// ApiClient — lớp gọi Web API dùng chung cho mọi task (tạo ở T40).
// Token gửi kèm: token truyền riêng (nếu có) -> token phiên đăng nhập
// thật trong Session (T14) -> token dev tạm khi chưa đăng nhập.
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import 'session.dart';

/// Lỗi trả về từ API: có message để hiện cho người dùng,
/// errorCode để code xử lý riêng (ví dụ LIMIT_EXCEEDED, PIN_INVALID...).
class ApiException implements Exception {
  ApiException(this.message, {this.errorCode});

  final String message;
  final String? errorCode;

  @override
  String toString() => message;
}

/// Thời gian chờ tối đa cho một lần gọi API. Không có timeout thì
/// khi máy ảo không tới được API (hoặc API treo), nút đăng nhập quay
/// mãi không báo lỗi — có timeout, app báo lỗi rõ ràng sau 15 giây.
const Duration _thoiGianChoToiDa = Duration(seconds: 15);

class ApiClient {
  ApiClient({http.Client? client, String? token})
      : _client = client ?? http.Client(),
        _token = token;

  final http.Client _client;

  /// Token truyền riêng cho lần gọi này (ví dụ ID token vừa lấy được
  /// ngay sau đăng nhập Google, trước khi lưu vào Session).
  final String? _token;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${_token ?? Session.token ?? 'dev:danh'}',
      };

  /// GET, trả về phần `data` trong envelope {success, message, data}.
  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final res = await _gui(() => _client.get(uri, headers: _headers));
    return _unwrap(res);
  }

  /// POST, body là Map (tự jsonEncode). Trả về phần `data`.
  Future<dynamic> post(String path, [Map<String, dynamic>? body]) async {
    final uri = Uri.parse('$baseUrl$path');
    final res = await _gui(() => _client.post(uri,
        headers: _headers, body: body == null ? null : jsonEncode(body)));
    return _unwrap(res);
  }

  /// PATCH, giống POST nhưng dùng cho cập nhật.
  Future<dynamic> patch(String path, [Map<String, dynamic>? body]) async {
    final uri = Uri.parse('$baseUrl$path');
    final res = await _gui(() => _client.patch(uri,
        headers: _headers, body: body == null ? null : jsonEncode(body)));
    return _unwrap(res);
  }

  /// DELETE, trả về phần `data` trong envelope.
  Future<dynamic> delete(String path) async {
    final uri = Uri.parse('$baseUrl$path');
    final res = await _gui(() => _client.delete(uri, headers: _headers));
    return _unwrap(res);
  }

  /// Gửi một request có timeout. Nếu máy chủ trả 401 (ID token
  /// Firebase hết hạn sau 1 giờ) và đang dùng token của phiên đăng
  /// nhập thật, xin cấp token mới rồi gửi lại đúng 1 lần — người
  /// dùng không phải đăng nhập lại. Token truyền riêng (dùng ngay
  /// lúc đăng nhập) và token dev không áp dụng cơ chế này.
  Future<http.Response> _gui(Future<http.Response> Function() thaoTac) async {
    var res = await thaoTac().timeout(_thoiGianChoToiDa);
    if (res.statusCode == 401 && _token == null) {
      final tokenMoi = await _lamMoiToken();
      if (tokenMoi != null) {
        res = await thaoTac().timeout(_thoiGianChoToiDa);
      }
    }
    return res;
  }

  /// Xin Firebase Auth cấp ID token mới cho người dùng hiện tại và
  /// lưu vào Session. Trả null khi không làm mới được (Firebase
  /// chưa khởi tạo, phiên Google đã bị đăng xuất hẳn, hoặc đang
  /// dùng token dev) — khi đó lỗi 401 giữ nguyên để màn hình báo.
  Future<String?> _lamMoiToken() async {
    final tokenCu = Session.token;
    if (tokenCu == null || tokenCu.startsWith('dev:')) return null;
    try {
      if (Firebase.apps.isEmpty) return null;
      final nguoiDung = FirebaseAuth.instance.currentUser;
      if (nguoiDung == null) return null;
      final tokenMoi = await nguoiDung.getIdToken(true);
      if (tokenMoi == null || tokenMoi == tokenCu) return null;
      await Session.capNhatToken(tokenMoi);
      return tokenMoi;
    } catch (_) {
      return null;
    }
  }

  /// Bóc envelope: success=true thì trả data, success=false thì ném lỗi.
  dynamic _unwrap(http.Response res) {
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (json['success'] == true) return json['data'];
    throw ApiException(
      json['message'] as String? ?? 'Có lỗi xảy ra',
      errorCode: json['errorCode'] as String?,
    );
  }
}
