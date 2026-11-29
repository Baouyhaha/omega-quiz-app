import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/favorite.dart';
import '../models/topic.dart';
import '../services/session.dart';
import '../services/favorite_service.dart';
import '../services/api_client.dart';
import '../services/topic_service.dart';
import 'mh07_danh_sach_bo_de_screen.dart';
import 'mh17_dot_thi_screen.dart';
import 'mh08_chi_tiet_bo_de_screen.dart';
import 'mh20_tao_sua_chu_de_screen.dart';
import 'mh21_quan_ly_thanh_vien_screen.dart';
import 'mh22_quan_ly_cau_hoi_screen.dart';
import 'mh27_thong_ke_chu_de_screen.dart';

class Mh06ChiTietChuDeScreen extends StatefulWidget {
  final Topic topic;

  const Mh06ChiTietChuDeScreen({
    super.key,
    required this.topic,
  });

  @override
  State<Mh06ChiTietChuDeScreen> createState() =>
      _Mh06ChiTietChuDeScreenState();
}

class _Mh06ChiTietChuDeScreenState extends State<Mh06ChiTietChuDeScreen> {
  late final TopicService _service;
  late final FavoriteService _favService;
  Set<String> _favs = {};
  bool _topicFav = false;
  // Số đợt thi khung giờ đang mở của chủ đề (huy hiệu tròn
  // trên nút Đợt thi khung giờ).
  int _soDotDangMo = 0;
  late Topic _topic;
  List<TopicExam> _exams = [];
  Map<String, int> _done = {};
  bool _loadingExams = true;
  String? _examsError;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _service = TopicService();
    _favService = FavoriteService();
    _topic = widget.topic;
    _loadExams();
    _checkOwner();
    _taiSoDotDangMo();
  }

  // Đếm đợt thi đang mở của chủ đề này. API contests chỉ
  // trả đợt của các chủ đề mình là chủ sở hữu/thành viên
  // nên người ngoài tự nhiên không thấy đợt nào.
  Future<void> _taiSoDotDangMo() async {
    try {
      final ds = await ApiClient().get('contests') as List;
      final n = ds
          .where((c) =>
              (c as Map)['topicId'] == _topic.id && c['status'] == 'OPEN')
          .length;
      if (mounted) setState(() => _soDotDangMo = n);
    } catch (_) {}
  }

  // Mở danh sách đợt thi khung giờ của riêng chủ đề này
  // (MH-17 lọc theo chủ đề; chủ sở hữu tạo đợt ngay tại đó,
  // form tự chọn sẵn chủ đề này).
  Future<void> _moDotThi() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Mh17DotThiScreen(locTopicId: _topic.id),
      ),
    );
    if (mounted) _taiSoDotDangMo();
  }

  Future<void> _checkOwner() async {
    try {
      final mine = await _service.getMine();
      for (final t in mine) {
        if (t.id == _topic.id && t.myRole != null && mounted) {
          setState(() => _topic = _topic.copyWith(myRole: t.myRole));
          return;
        }
      }
    } catch (_) {}
  }

  Future<void> _loadTopic() async {
    try {
      final updated = await _service.getTopic(_topic.id);
      if (!mounted) return;
      setState(() => _topic = updated.copyWith(myRole: _topic.myRole));
    } catch (_) {}
  }

  Future<void> _loadExams() async {
    setState(() {
      _loadingExams = true;
      _examsError = null;
    });
    try {
      final list = await _service.getExams(_topic.id);
      final done = await _service.getDoneAttempts();
      final favs = await _favService.getFavorites();
      bool topicFav = _topicFav;
      try {
        final tfavs = await _favService.getFavoriteTopics();
        topicFav = tfavs.any((t) => t.id == _topic.id);
      } catch (_) {
        // Không tải được trạng thái yêu thích chủ đề: giữ nguyên.
      }
      if (!mounted) return;
      setState(() {
        _exams = list;
        _done = done;
        _favs = favs.map((e) => e.examId).toSet();
        _topicFav = topicFav;
        _loadingExams = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _examsError = e.toString().replaceFirst('Exception: ', '');
        _loadingExams = false;
      });
    }
  }

  Future<void> _toggleTopicFav() async {
    final truoc = _topicFav;
    setState(() => _topicFav = !truoc);
    try {
      final sau = await _favService.toggleFavoriteTopic(_topic.id);
      if (!mounted) return;
      setState(() => _topicFav = sau);
    } catch (e) {
      if (!mounted) return;
      setState(() => _topicFav = truoc);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _toggleFav(TopicExam exam) async {
    final fav = FavoriteExam(
      examId: exam.id,
      topicId: _topic.id,
      examTitle: exam.title,
      topicName: _topic.name,
      questionCount: exam.questionCount,
      durationMinutes: exam.durationMinutes,
    );
    final nowFav = await _favService.toggleFavorite(fav);
    if (!mounted) return;
    setState(() {
      if (nowFav) {
        _favs.add(exam.id);
      } else {
        _favs.remove(exam.id);
      }
    });
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _showForm() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => Mh20TaoSuaChuDeScreen(
          token: Session.token ?? 'dev:thinh',
          topic: _topic,
        ),
      ),
    );
    if (changed == true && mounted) {
      _showSnack('Đã sửa chủ đề');
      Navigator.pop(context, true);
    }
  }

  Future<void> _join() async {
    try {
      final result = await _service.joinTopic(_topic.id);
      if (!mounted) return;
      _showSnack(
        result['alreadyMember'] == true
            ? 'Đã là thành viên của chủ đề'
            : 'Đã tham gia chủ đề',
      );
      await _checkOwner();
      await _loadTopic();
      await _loadExams();
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  // Mở MH-22 Quản lý câu hỏi của ĐÚNG chủ đề đang xem (trước
  // đây không màn nào mở tới MH-22, mà route mặc định lại trỏ
  // vào topic_anh nên trang tạo câu hỏi coi như mất tích).
  // Mở MH-27 Thống kê chủ đề (số liệu thật từ API).
  void _moThongKeChuDe() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Mh27ThongKeChuDeScreen(topicId: _topic.id),
      ),
    );
  }

  Future<void> _moQuanLyCauHoi() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Mh22QuanLyCauHoiScreen(topicId: _topic.id),
      ),
    );
    if (!mounted) return;
    await _loadTopic();
    await _loadExams();
  }

  Future<void> _createExamQuick() async {
    if (_topic.questionCount == 0) {
      _showSnack(
          'Chủ đề chưa có câu hỏi nào — thêm câu hỏi vào kho trước khi tạo bộ đề');
      return;
    }
    final titleController = TextEditingController();
    String? error;
    try {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Tạo bộ đề nhanh'),
              content: TextField(
                controller: titleController,
                decoration: InputDecoration(
                  hintText: 'Nhập tên bộ đề',
                  labelText: 'Tên bộ đề',
                  errorText: error,
                ),
                onChanged: (_) {
                  if (error != null) setDialogState(() => error = null);
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (titleController.text.trim().isEmpty) {
                      setDialogState(() => error = 'Nhập tên bộ đề');
                      return;
                    }
                    Navigator.pop(ctx, true);
                  },
                  child: const Text('Tạo'),
                ),
              ],
            );
          },
        ),
      );
      if (!mounted) return;
      final title = titleController.text.trim();
      if (ok != true || title.isEmpty) return;
      try {
        final exam =
            await _service.createExamRandom(topicId: _topic.id, title: title);
        if (!mounted) return;
        _showSnack('Đã tạo bộ đề với ${exam.questionCount} câu');
        await _loadExams();
      } catch (e) {
        if (!mounted) return;
        _showSnack(e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      titleController.dispose();
    }
  }

  Future<void> _confirmDelete() async {
    final hasContent = _topic.examCount > 0 || _topic.questionCount > 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa chủ đề'),
        content: Text(
          hasContent
              ? 'Chủ đề này còn ${_topic.examCount} bộ đề và ${_topic.questionCount} câu hỏi. Xóa chủ đề sẽ làm các bộ đề và câu hỏi đó không còn chủ đề. Vẫn xóa?'
              : 'Xóa chủ đề ${_topic.name}?',
        ),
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
    setState(() => _busyId = _topic.id);
    try {
      await _service.deleteTopic(_topic.id);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1D1B2E),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF6E6A8A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String text, {Color? color, Color? background}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background ?? (color ?? kPrimary).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color ?? kPrimary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final readOnly = _topic.ownerExpired;
    final busy = _busyId == _topic.id;
    final examCount =
        _loadingExams || _examsError != null ? _topic.examCount : _exams.length;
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
        title: Text(
          _topic.name,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1D1B2E),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(_topicFav ? Icons.favorite : Icons.favorite_border),
            color: _topicFav
                ? const Color(0xFFE53935)
                : const Color(0xFF1D1B2E),
            tooltip: 'Yêu thích chủ đề',
            onPressed: _toggleTopicFav,
          ),
          if (_topic.isOwner && !readOnly)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              color: const Color(0xFF1D1B2E),
              onPressed: busy ? null : _showForm,
              tooltip: 'Sửa chủ đề',
            ),
          if (_topic.isOwner)
            IconButton(
              icon: const Icon(Icons.group_outlined),
              color: const Color(0xFF1D1B2E),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => Mh21QuanLyThanhVienScreen(
                    topicId: _topic.id,
                    topicName: _topic.name,
                  ),
                ),
              ),
              tooltip: 'Quản lý thành viên',
            ),
          if (_topic.isOwner && !readOnly)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              color: kError,
              onPressed: busy ? null : _confirmDelete,
              tooltip: 'Xóa chủ đề',
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(
            children: [
              _topic.isPublic
                  ? _chip(
                      'Công khai',
                      color: const Color(0xFF1E9E5A),
                      background: const Color(0xFFE9F8F0),
                    )
                  : _chip('Riêng tư'),
              if (readOnly) ...[
                const SizedBox(width: 8),
                _chip('Chỉ đọc', color: const Color(0xFFFF9F1C)),
              ],
            ],
          ),
          if (_topic.description.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              _topic.description,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF1D1B2E),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Row(
              children: [
                _stat('${_topic.questionCount}', 'câu hỏi'),
                _stat('$examCount', 'bộ đề'),
                _stat('${_topic.memberCount}', 'thành viên'),
              ],
            ),
          ),
          if (_topic.myRole == null && !readOnly) ...[
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _join,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Tham gia',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
          if (readOnly) ...[
            const SizedBox(height: 12),
            const Text(
              'Chủ đề chỉ đọc — chủ sở hữu đã hết hạn gói',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFFFF9F1C),
              ),
            ),
          ],
          if (_topic.isOwner && !readOnly) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _createExamQuick,
                style: OutlinedButton.styleFrom(
                  foregroundColor: kPrimary,
                  side: const BorderSide(color: kPrimary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  '+ Tạo bộ đề nhanh',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _moQuanLyCauHoi,
                style: OutlinedButton.styleFrom(
                  foregroundColor: kPrimary,
                  side: const BorderSide(color: kPrimary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Ngân hàng câu hỏi',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _moThongKeChuDe,
                style: OutlinedButton.styleFrom(
                  foregroundColor: kPrimary,
                  side: const BorderSide(color: kPrimary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Thống kê chủ đề',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
          // Đợt thi khung giờ: đặt ngay ngoài trang chủ đề cho
          // dễ thấy (trước đây phải vào sâu trong sảnh Thi đấu).
          // Chỉ chủ sở hữu + thành viên thấy nút này — khớp
          // luật API: chỉ thành viên mới thấy và thi được đợt.
          // Huy hiệu tròn đỏ = số đợt đang mở.
          if (_topic.myRole != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _moDotThi,
                style: OutlinedButton.styleFrom(
                  foregroundColor: kPrimary,
                  side: const BorderSide(color: kPrimary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.emoji_events_outlined, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Đợt thi khung giờ',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (_soDotDangMo > 0) ...[
                      const SizedBox(width: 8),
                      Badge(
                        label: Text('$_soDotDangMo'),
                        backgroundColor: kError,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Bộ đề',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1D1B2E),
                ),
              ),
              if (_exams.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => Mh07DanhSachBoDeScreen(
                          topic: _topic,
                        ),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      Text(
                        'Xem tất cả (${_exams.length})',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: kPrimary,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: kPrimary,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_loadingExams)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: CircularProgressIndicator(color: kPrimary),
              ),
            )
          else if (_examsError != null)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_examsError!, style: const TextStyle(color: kError)),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _loadExams,
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            )
          else if (_exams.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Chưa có bộ đề nào',
                  style: TextStyle(color: Color(0xFF6E6A8A)),
                ),
              ),
            )
          else ...[
            ..._exams.take(3).map(
              (exam) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    title: Text(
                      exam.title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      exam.durationMinutes > 0
                          ? '${exam.questionCount} câu · ${exam.durationMinutes} phút'
                          : '${exam.questionCount} câu',
                      style: const TextStyle(color: Color(0xFF6E6A8A)),
                    ),
                    trailing: IconButton(
                      icon: Icon(
                        _favs.contains(exam.id)
                            ? Icons.favorite
                            : Icons.favorite_outline,
                        color: _favs.contains(exam.id)
                            ? const Color(0xFFE53935)
                            : const Color(0xFFB9B3D1),
                      ),
                      onPressed: () => _toggleFav(exam),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => Mh08ChiTietBoDeScreen(
                            topic: _topic,
                            exam: exam,
                            doneCount: _done[exam.id] ?? 0,
                          ),
                        ),
                      ).then((_) => _loadExams());
                    },
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
