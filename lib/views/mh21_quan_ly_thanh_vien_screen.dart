import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/uy_theme.dart';
import '../services/api_client.dart';
import '../services/topic_service.dart';
import '../widgets/nut_chinh_widget.dart';

// ============================================================
// MH-21 — Quản lý thành viên (chủ sở hữu chủ đề)
// Luồng: L4 (chủ sở hữu mời thành viên), L5 (trạng thái lời mời)
// Vào từ: MH-06 (chi tiết chủ đề, nút Quản lý thành viên — chỉ
//         hiện với chủ sở hữu)
// Bố cục: theo mockup Figma MH-21 (ô mời email, nút Gửi lời mời,
//         2 mục Đã tham gia / Lời mời đang chờ)
// Dữ liệu thật (nối tối 29/11/2026): GET topics/{id}/members,
//         POST topics/{id}/invitations, DELETE topics/{id}/members/{userId}
//         qua TopicService/ApiClient. Mục "Lời mời đang chờ" hiện
//         các email vừa mời trong phiên mở màn này (API chưa có
//         endpoint liệt kê lời mời theo chủ đề cho chủ sở hữu;
//         người được mời thấy lời mời ở trang chủ của họ).
// ============================================================

class Mh21QuanLyThanhVienScreen extends StatefulWidget {
  final String topicId;
  final String topicName;

  const Mh21QuanLyThanhVienScreen({
    super.key,
    required this.topicId,
    required this.topicName,
  });

  @override
  State<Mh21QuanLyThanhVienScreen> createState() =>
      _Mh21QuanLyThanhVienScreenState();
}

class _Mh21QuanLyThanhVienScreenState
    extends State<Mh21QuanLyThanhVienScreen> {
  final TopicService _service = TopicService();
  final TextEditingController _emailCtrl = TextEditingController();

  List<Map<String, dynamic>> _members = [];
  final List<String> _pendingSession = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;

  static const _palette = [
    0xFF6C4CF1,
    0xFF118AB2,
    0xFFEF476F,
    0xFF06D6A0,
    0xFFFF9F1C,
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final members = await _service.getMembers(widget.topicId);
      if (!mounted) return;
      setState(() {
        _members = members;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException ? e.message : 'Không tải được danh sách thành viên';
        _loading = false;
      });
    }
  }

  Future<void> _invite() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _snack('Nhập email hợp lệ trước khi gửi lời mời');
      return;
    }
    setState(() => _sending = true);
    try {
      await _service.inviteMembers(widget.topicId, [email]);
      if (!mounted) return;
      setState(() {
        _pendingSession.add(email);
        _sending = false;
      });
      _emailCtrl.clear();
      _snack('Đã gửi lời mời tới $email');
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      _snack(e is ApiException ? e.message : 'Gửi lời mời thất bại');
    }
  }

  Future<void> _remove(Map<String, dynamic> member) async {
    final name = member['name'] as String? ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa thành viên'),
        content: Text('Xóa $name khỏi chủ đề này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa', style: TextStyle(color: kError)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _service.removeMember(
        widget.topicId,
        member['userId'] as String,
      );
      if (!mounted) return;
      _snack('Đã xóa $name khỏi chủ đề');
      _load();
    } catch (e) {
      if (!mounted) return;
      _snack(e is ApiException ? e.message : 'Xóa thành viên thất bại');
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  String _chuDau(String name) {
    final t = name.trim();
    if (t.isEmpty) return '?';
    return t.split(' ').last[0].toUpperCase();
  }

  String _joinedText(String? iso) {
    final d = iso == null ? null : DateTime.tryParse(iso);
    if (d == null) return 'Đã tham gia';
    return 'Tham gia ${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Thành viên — ${widget.topicName}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _load,
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text('Mời thành viên',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'Nhập email người muốn mời',
                      ),
                    ),
                    const SizedBox(height: 12),
                    NutChinh(
                      text: _sending ? 'Đang gửi...' : 'Gửi lời mời',
                      onPressed: _sending ? null : _invite,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Miễn phí: tối đa 10 thành viên/chủ đề',
                      style: TextStyle(color: kTextSub, fontSize: 13),
                    ),
                    const SizedBox(height: 18),
                    Text('Đã tham gia (${_members.length})',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 10),
                    if (_members.isEmpty)
                      const Text(
                        'Chưa có thành viên nào. Mời bạn bè bằng email ở trên.',
                        style: TextStyle(color: kTextSub),
                      ),
                    for (final tv in _members)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Color(_palette[
                                (tv['name'] as String? ?? '?')
                                        .hashCode
                                        .abs() %
                                    _palette.length]),
                            child: Text(
                              _chuDau(tv['name'] as String? ?? '?'),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900),
                            ),
                          ),
                          title: Text(tv['name'] as String? ?? '',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800)),
                          subtitle: Text(
                            '${tv['email'] as String? ?? ''}\n${_joinedText(tv['joinedAt'] as String?)}',
                            style: const TextStyle(color: kTextSub),
                          ),
                          isThreeLine: true,
                          trailing: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: kError,
                              side: const BorderSide(color: kError),
                              minimumSize: const Size(56, 36),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            onPressed: () => _remove(tv),
                            child: const Text('Xóa'),
                          ),
                        ),
                      ),
                    if (_pendingSession.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text('Lời mời đang chờ (${_pendingSession.length})',
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 10),
                      for (final email in _pendingSession)
                        Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(email,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: kWarning.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text('Đang chờ',
                                  style: TextStyle(
                                      color: Color(0xFF8A6D00),
                                      fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
    );
  }
}
