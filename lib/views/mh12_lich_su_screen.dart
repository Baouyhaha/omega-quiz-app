// MH-12 — Lịch sử làm bài
// Luồng: L3 (Ôn tập câu sai) — vào từ MH-03 Hồ sơ / thanh dưới.
// Vào từ: MH-03 Hồ sơ, thanh dưới.
// Đi tiếp: MH-13 Ôn tập câu sai (nút "Ôn tập câu sai" đầu danh sách khi có lịch sử).
// Dữ liệu giả: không có — lịch sử lấy từ GET attempts/mine.
// Chức năng thật: T24 (lịch sử) / T26 (nối MH-03, Reset).
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/study.dart';
import '../services/study_service.dart';
import 'mh05_chu_de_screen.dart';
import 'mh13_on_tap_cau_sai_screen.dart';

class Mh12LichSuScreen extends StatefulWidget {

  const Mh12LichSuScreen({super.key});

  @override
  State<Mh12LichSuScreen> createState() => _Mh12LichSuScreenState();
}

class _Mh12LichSuScreenState extends State<Mh12LichSuScreen> {
  late final StudyService _service;
  List<AttemptHistory> _history = [];
  String? _locTopicId;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = StudyService();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _service.getHistory();
      if (!mounted) return;
      setState(() {
        _history = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  /// Các chủ đề có mặt trong lịch sử — nguồn cho bộ lọc theo
  /// chủ đề (mục 25 barem). API attempts/mine đã trả topicId +
  /// topicName cho từng lượt làm.
  Map<String, String> get _cacChuDe {
    final m = <String, String>{};
    for (final h in _history) {
      final id = h.topicId;
      final ten = h.topicName;
      if (id != null && ten != null && ten.isNotEmpty) m[id] = ten;
    }
    return m;
  }

  List<AttemptHistory> get _daLoc => _locTopicId == null
      ? _history
      : _history.where((h) => h.topicId == _locTopicId).toList();

  Widget _hangLocChuDe() {
    final cac = _cacChuDe;
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('Tất cả chủ đề'),
              selected: _locTopicId == null,
              onSelected: (_) => setState(() => _locTopicId = null),
            ),
          ),
          for (final e in cac.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(e.value),
                selected: _locTopicId == e.key,
                onSelected: (_) => setState(() => _locTopicId = e.key),
              ),
            ),
        ],
      ),
    );
  }

  void _openWrongReview() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Mh13OnTapCauSaiScreen(),
      ),
    );
  }

  void _openTopics() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Mh05ChuDeScreen(),
      ),
    );
  }

  String _formatDate(String? value) {
    if (value == null || value.isEmpty) return '';
    try {
      final d = DateTime.parse(value);
      final day = d.day.toString().padLeft(2, '0');
      final month = d.month.toString().padLeft(2, '0');
      return '$day/$month/${d.year}';
    } catch (_) {
      return value;
    }
  }

  String _formatScore(double? score) {
    if (score == null) return '';
    return score.toStringAsFixed(1);
  }

  String _formatDuration(int? seconds) {
    if (seconds == null) return '';
    if (seconds < 60) return '$seconds giây';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (s == 0) return '$m phút';
    return '$m phút $s giây';
  }

  Widget _historyRow(AttemptHistory h) {
    final date = _formatDate(h.submittedAt);
    final isOffline = h.score == null;
    final scoreText =
        h.score == null ? '' : '${_formatScore(h.score)} điểm';
    final durationText = _formatDuration(h.durationSeconds);
    final sub = isOffline
        ? ''
        : [scoreText, date, durationText]
            .where((e) => e.isNotEmpty)
            .join(' · ');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kDisabledBg),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  h.examTitle ?? 'Bài làm',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: kTextPrimary,
                  ),
                ),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    sub,
                    style: const TextStyle(
                      fontSize: 13,
                      color: kTextSecondary,
                    ),
                  ),
                ],
                if (isOffline) ...[
                  const SizedBox(height: 4),
                  const Text(
                    'Chưa đồng bộ',
                    style: TextStyle(
                      fontSize: 13,
                      color: kWarning,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isOffline)
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                color: kWarning,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.priority_high,
                size: 18,
                color: kSurface,
              ),
            ),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: kPrimary));
    }
    if (_error != null) {
      return Center(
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
      );
    }
    if (_history.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: kPrimaryTint,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: kProgressTrack,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Chưa có lịch sử làm bài',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kTextPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Làm bài đầu tiên của bạn ngay!',
              style: TextStyle(color: kTextSecondary),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 160,
              height: 48,
              child: ElevatedButton(
                onPressed: _openTopics,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(160, 48),
                  backgroundColor: kPrimary,
                  foregroundColor: kSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Tìm bộ đề',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        SizedBox(
          height: 52,
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _openWrongReview,
            style: OutlinedButton.styleFrom(
              foregroundColor: kPrimary,
              side: const BorderSide(color: kPrimary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Ôn tập câu sai',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        if (_cacChuDe.isNotEmpty) ...[
          const SizedBox(height: 12),
          _hangLocChuDe(),
        ],
        const SizedBox(height: 12),
        if (_daLoc.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 24),
            child: Center(
              child: Text(
                'Chưa có lượt làm nào thuộc chủ đề này.',
                style: TextStyle(color: kTextSecondary),
              ),
            ),
          )
        else
          ..._daLoc.map(_historyRow),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kBackground,
        elevation: 0,
        leadingWidth: 40,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, size: 32),
          color: kTextPrimary,
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'Lịch sử',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: kTextPrimary,
          ),
        ),
      ),
      body: _body(),
    );
  }
}
