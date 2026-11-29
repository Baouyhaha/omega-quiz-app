import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/friend.dart';
import '../services/session.dart';
import '../services/api_client.dart';
import '../services/friend_service.dart';
import 'mh16_doi_khang_screen.dart';
import '../utils/rank_helper.dart' hide pointsToNextRank;

class Mh15BanBeScreen extends StatefulWidget {

  const Mh15BanBeScreen({super.key});

  @override
  State<Mh15BanBeScreen> createState() => _Mh15BanBeScreenState();
}

class _Mh15BanBeScreenState extends State<Mh15BanBeScreen> {
  late final FriendService _service;
  late final String _myUid;
  final TextEditingController _emailController = TextEditingController();
  List<Friend> _friends = [];
  List<FriendRequest> _pending = [];
  bool _loading = true;
  String? _error;
  String? _busyId;
  bool _sending = false;
  String? _searchMessage;
  bool _searchOk = false;

  @override
  void initState() {
    super.initState();
    _service = FriendService();
    // Ma nguoi dung lay tu ho so phien dang nhap (Google). Che do
    // dev khong co ho so thi suy tu token dev (dang dev:<uid>).
    // Truoc day suy tu chuoi token that — token Google khong co
    // dang do nen man ban be khong nhan ra "day la minh".
    final phien = Session.token;
    _myUid = Session.profile?['uid'] as String? ??
        (phien != null && phien.startsWith('dev:')
            ? phien.substring(4)
            : '');
    _load();
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.getFriends();
      if (!mounted) return;
      setState(() {
        _friends = result.friends;
        _pending = result.pending;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _accept(FriendRequest request) async {
    setState(() => _busyId = request.id);
    try {
      await _service.acceptRequest(request.id);
      await _load();
      if (!mounted) return;
      _showSnack('Đã kết bạn với ${request.from.name}');
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _reject(FriendRequest request) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Từ chối lời mời'),
        content: Text(
          'Từ chối lời mời kết bạn của ${request.from.name}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Từ chối'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busyId = request.id);
    try {
      await _service.rejectRequest(request.id);
      await _load();
      if (!mounted) return;
      _showSnack('Đã từ chối lời mời');
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _unfriend(Friend friend) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hủy kết bạn'),
        content: Text('Hủy kết bạn với ${friend.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hủy kết bạn',
              style: TextStyle(color: kError),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busyId = friend.uid);
    try {
      await _service.unfriend(friend.uid);
      await _load();
      if (!mounted) return;
      _showSnack('Đã hủy kết bạn');
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  /// Mời đấu 1-1 nhanh với bạn bè: chọn chủ đề → tạo phòng
  /// (POST /battles) → mở thẳng MH-16 ở phòng chờ. Mã phòng
  /// hiện ngay trong phòng chờ để gửi cho bạn; bạn mở tab
  /// Thi đấu, nhập mã là vào trận.
  Future<void> _moiDau(Friend friend) async {
    List<Map<String, dynamic>> chuDes = [];
    try {
      final mine = await ApiClient().get('topics/mine') as List<dynamic>;
      chuDes = mine.cast<Map<String, dynamic>>();
      final pub = await ApiClient().get('topics/public',
          query: {'limit': '20'}) as Map<String, dynamic>;
      final ids = chuDes.map((t) => t['id']).toSet();
      for (final t in pub['items'] as List<dynamic>) {
        final m = t as Map<String, dynamic>;
        if (!ids.contains(m['id'])) chuDes.add(m);
      }
    } on ApiException catch (e) {
      _showSnack(e.message);
      return;
    } catch (_) {
      _showSnack('Không tải được danh sách chủ đề');
      return;
    }
    if (!mounted) return;
    if (chuDes.isEmpty) {
      _showSnack('Chưa có chủ đề nào để thi đấu');
      return;
    }
    final topicId = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Chọn chủ đề đấu với ${friend.name}'),
        children: [
          for (final t in chuDes)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, t['id'] as String),
              child: Text((t['name'] ?? 'Chủ đề') as String),
            ),
        ],
      ),
    );
    if (topicId == null || !mounted) return;
    try {
      final phong = await ApiClient().post('battles', {
        'topicId': topicId,
        'questionCount': 10,
      }) as Map<String, dynamic>;
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Mh16DoiKhangScreen(phongChoSan: phong),
        ),
      );
    } on ApiException catch (e) {
      _showSnack(e.message);
    } catch (_) {
      _showSnack('Tạo phòng thất bại');
    }
  }

  void _showFriendDetail(Friend friend) {
    final next = pointsToNextRank(friend.rankScore);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: _avatarColor(friend),
              child: Text(
                friend.initial,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              friend.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(friend.email, style: const TextStyle(color: kTextSecondary)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Hạng', style: TextStyle(color: kTextSecondary)),
                Row(
                  children: [
                    Image.asset(
                      iconRank(friend.animalRank),
                      width: 24,
                      height: 24,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      friend.animalRank,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Điểm rank', style: TextStyle(color: kTextSecondary)),
                Text(
                  '${friend.rankScore} điểm',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: kPrimary,
                  ),
                ),
              ],
            ),
            if (next > 0) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Còn thiếu', style: TextStyle(color: kTextSecondary)),
                  Text('$next điểm lên hạng sau'),
                ],
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _moiDau(friend);
            },
            child: const Text('Mời đấu 1-1'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _unfriend(friend);
            },
            child: const Text(
              'Hủy kết bạn',
              style: TextStyle(color: kError),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  Future<void> _sendRequest() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      setState(() {
        _searchMessage = 'Nhập đúng email, ví dụ 0306241504@caothang.edu.vn';
        _searchOk = false;
      });
      return;
    }
    setState(() {
      _sending = true;
      _searchMessage = null;
    });
    try {
      await _service.sendRequest(email);
      _emailController.clear();
      await _load();
      if (!mounted) return;
      setState(() {
        _searchMessage = 'Đã gửi lời mời kết bạn';
        _searchOk = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _searchMessage = e.toString().replaceFirst('Exception: ', '');
        _searchOk = false;
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Color _avatarColor(Friend friend) {
    switch (friend.uid) {
      case 'uy':
        return const Color(0xFF6C4CF1);
      case 'thinh':
        return const Color(0xFF118AB2);
      case 'dinh':
        return const Color(0xFFEF476F);
      case 'danh':
        return const Color(0xFF00BFA6);
    }
    const palette = [
      Color(0xFF6C4CF1),
      Color(0xFF118AB2),
      Color(0xFFEF476F),
      Color(0xFF00BFA6),
      Color(0xFFFF9F1C),
    ];
    var hash = 0;
    for (final code in friend.uid.codeUnits) {
      hash = (hash * 31 + code) % palette.length;
    }
    return palette[hash];
  }

  Widget _avatar(Friend friend) {
    return CircleAvatar(
      radius: 24,
      backgroundColor: _avatarColor(friend),
      child: Text(
        friend.initial,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: Color(0xFF1D1B2E),
        ),
      ),
    );
  }

  Widget _requestCard(FriendRequest request) {
    final busy = _busyId == request.id;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _avatar(request.from),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.from.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1D1B2E),
                      ),
                    ),
                    if (request.from.rankScore > 0) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Image.asset(
                            iconRank(request.from.animalRank),
                            width: 24,
                            height: 24,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${request.from.animalRank} · ${request.from.rankScore} điểm',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6E6A8A),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: busy ? null : () => _accept(request),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Chấp nhận',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    onPressed: busy ? null : () => _reject(request),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kPrimary,
                      side: const BorderSide(color: kPrimary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Từ chối',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _friendRow(Friend friend) {
    final busy = _busyId == friend.uid;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: InkWell(
        onTap: () => _showFriendDetail(friend),
        onLongPress: busy ? null : () => _unfriend(friend),
        child: Row(
          children: [
            _avatar(friend),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    friend.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1D1B2E),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: friend.isOnline
                              ? kSuccess
                              : const Color(0xFF9CA3AF),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        friend.isOnline ? 'Đang online' : 'Ngoại tuyến',
                        style: TextStyle(
                          fontSize: 13,
                          color: friend.isOnline
                              ? kSuccess
                              : const Color(0xFF6E6A8A),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (friend.uid != _myUid)
              SizedBox(
                width: 96,
                height: 36,
                child: ElevatedButton(
                  onPressed: null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    disabledBackgroundColor: kPrimary,
                    disabledForegroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Đấu 1-1',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(message, style: const TextStyle(color: kTextSecondary)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F4FF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, size: 32),
          color: const Color(0xFF1D1B2E),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'Bạn bè',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1D1B2E),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: const TextStyle(color: kError)),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _load,
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          enabled: !_sending,
                          decoration: InputDecoration(
                            hintText: 'Tìm bạn theo email',
                            hintStyle: const TextStyle(
                              color: Color(0xFF6E6A8A),
                            ),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: Color(0xFF6E6A8A),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFFD1D5DB),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFFD1D5DB),
                              ),
                            ),
                          ),
                          onSubmitted: (_) => _sendRequest(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 92,
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _sending ? null : _sendRequest,
                                child: const Text('Tìm'),
                              ),
                            ),
                          ],
                        ),
                        if (_searchMessage != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _searchMessage!,
                            style: TextStyle(
                              color: _searchOk ? kSuccess : kError,
                            ),
                          ),
                        ],
                        _sectionTitle('Lời mời kết bạn'),
                        if (_pending.isEmpty)
                          _emptyState('Không có lời mời nào đang chờ')
                        else
                          ..._pending.map(_requestCard),
                        _sectionTitle('Bạn bè'),
                        if (_friends.isEmpty)
                          _emptyState('Chưa có bạn bè nào')
                        else
                          ..._friends.map(_friendRow),
                      ],
                    ),
    );
  }
}
