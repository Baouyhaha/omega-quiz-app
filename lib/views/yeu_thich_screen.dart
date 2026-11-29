// Màn Bộ đề yêu thích (T42): danh sách các bộ đề đã bấm
// trái tim ở MH-06/MH-08. Trước đây chỉ có nút ghim yêu
// thích + API, không có màn nào liệt kê nên ghim xong
// không xem lại được. Vào từ MH-03 Hồ sơ.
// Dữ liệu thật: GET favorites qua FavoriteService; bấm vào
// 1 bộ đề thì tải bản đầy đủ (GET exams/{id} + topics/{id})
// rồi mở MH-08 như từ MH-06.
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/favorite.dart';
import '../models/topic.dart';
import '../services/api_client.dart';
import '../services/favorite_service.dart';
import 'mh08_chi_tiet_bo_de_screen.dart';

class YeuThichScreen extends StatefulWidget {
  const YeuThichScreen({super.key});

  @override
  State<YeuThichScreen> createState() => _YeuThichScreenState();
}

class _YeuThichScreenState extends State<YeuThichScreen> {
  final _service = FavoriteService();
  List<FavoriteExam> _ds = [];
  Map<String, int> _done = {};
  bool _dangTai = true;
  String? _loi;
  String? _dangMoId;

  @override
  void initState() {
    super.initState();
    _tai();
  }

  Future<void> _tai() async {
    setState(() {
      _dangTai = true;
      _loi = null;
    });
    try {
      final ds = await _service.getFavorites();
      // Số lượt đã làm từng bộ đề (để MH-08 hiện đúng số
      // lượt còn lại) — đếm từ attempts/mine như MH-06.
      final done = <String, int>{};
      try {
        final attempts = await ApiClient().get('attempts/mine') as List;
        for (final a in attempts) {
          final m = a as Map<String, dynamic>;
          if (m['status'] != 'IN_PROGRESS') {
            final eid = m['examId'] as String?;
            if (eid != null) done[eid] = (done[eid] ?? 0) + 1;
          }
        }
      } catch (_) {
        // Không đếm được lượt đã làm: để trống, không chặn
        // danh sách yêu thích.
      }
      if (!mounted) return;
      setState(() {
        _ds = ds;
        _done = done;
        _dangTai = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loi = e.message;
        _dangTai = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loi = 'Không tải được danh sách yêu thích. '
            'Kiểm tra API đã chạy chưa.';
        _dangTai = false;
      });
    }
  }

  Future<void> _moBoDe(FavoriteExam fav) async {
    setState(() => _dangMoId = fav.examId);
    try {
      final examData = await ApiClient().get('exams/${fav.examId}');
      final topicData = await ApiClient().get('topics/${fav.topicId}');
      if (!mounted) return;
      final exam = TopicExam.fromJson(examData as Map<String, dynamic>);
      final topic = Topic.fromJson(topicData as Map<String, dynamic>);
      setState(() => _dangMoId = null);
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Mh08ChiTietBoDeScreen(
            topic: topic,
            exam: exam,
            doneCount: _done[fav.examId] ?? 0,
          ),
        ),
      );
      _tai();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _dangMoId = null);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _boYeuThich(FavoriteExam fav) async {
    try {
      await ApiClient().delete('exams/${fav.examId}/favorite');
      if (!mounted) return;
      setState(
          () => _ds = _ds.where((e) => e.examId != fav.examId).toList());
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bộ đề yêu thích')),
      body: _than(),
    );
  }

  Widget _than() {
    if (_dangTai) return const Center(child: CircularProgressIndicator());
    if (_loi != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_loi!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kTextSecondary)),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _tai, child: const Text('Thử lại')),
            ],
          ),
        ),
      );
    }
    if (_ds.isEmpty) {
      return RefreshIndicator(
        onRefresh: _tai,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            Center(
              child: Text(
                'Chưa có bộ đề yêu thích nào.\n'
                'Bấm trái tim ở một bộ đề để lưu vào đây.',
                textAlign: TextAlign.center,
                style: TextStyle(color: kTextSecondary),
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _tai,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _ds.length,
        itemBuilder: (context, i) {
          final fav = _ds[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text(fav.examTitle,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${fav.topicName} · ${fav.questionCount} câu '
                  '· ${fav.durationMinutes} phút'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_dangMoId == fav.examId)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  IconButton(
                    icon: const Icon(Icons.favorite,
                        color: Color(0xFFE53935)),
                    tooltip: 'Bỏ yêu thích',
                    onPressed: () => _boYeuThich(fav),
                  ),
                ],
              ),
              onTap: () => _moBoDe(fav),
            ),
          );
        },
      ),
    );
  }
}
