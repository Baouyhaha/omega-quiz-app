/// MH-17 — Đợt thi khung giờ.
/// Luồng: L7 (Thi theo khung giờ).
/// Vào từ: thanh dưới mục Thi đấu.
/// Đi tiếp tới: MH-09 Làm bài (bấm Vào thi) /
///   MH-18 Kết quả đợt thi (đợt đã kết thúc — Xem kết quả).
/// Thanh dưới do shell (khung điều hướng) cấp — màn này không tự gắn nav.
/// Dữ liệu thật: API contests qua DotThiViewModel (task T28).
/// Không có lobby — mô hình cũ đã bỏ, đợt thi theo khung giờ (UC20).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/dinh_dang.dart';
import '../services/api_client.dart';
import '../viewmodels/dot_thi_viewmodel.dart';

class Mh17DotThiScreen extends StatelessWidget {
  /// Mở từ trang chi tiết chủ đề (MH-06): chỉ hiện đợt thi
  /// của chủ đề đó. Mở từ sảnh Thi đấu thì để trống (tất cả).
  final String? locTopicId;

  const Mh17DotThiScreen({super.key, this.locTopicId});

  @override
  Widget build(BuildContext context) {
    // ViewModel riêng của màn này (như MH-14): tạo + tải danh sách ngay.
    return ChangeNotifierProvider(
      create: (_) => DotThiViewModel()..taiDanhSachDotThi(),
      child: _Mh17NoiDung(locTopicId: locTopicId),
    );
  }
}

class _Mh17NoiDung extends StatefulWidget {
  final String? locTopicId;

  const _Mh17NoiDung({this.locTopicId});

  @override
  State<_Mh17NoiDung> createState() => _Mh17NoiDungState();
}

class _Mh17NoiDungState extends State<_Mh17NoiDung> {
  Timer? _dongHo;

  @override
  void initState() {
    super.initState();
    // Cập nhật dòng đếm ngược mỗi giây (chỉ vẽ lại giao diện,
    // không gọi API — dữ liệu đợt thi chỉ tải lại khi kéo xuống).
    _dongHo = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _dongHo?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DotThiViewModel>();
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Đợt thi khung giờ')),
      body: _noiDung(context, vm, textTheme),
    );
  }

  Widget _noiDung(
      BuildContext context, DotThiViewModel vm, TextTheme textTheme) {
    // Trạng thái đang tải.
    if (vm.dangTai) {
      return const Center(child: CircularProgressIndicator());
    }
    // Trạng thái lỗi (API chưa chạy / mất mạng) + nút Thử lại.
    if (vm.loi != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(vm.loi!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kTextSecondary)),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: vm.taiDanhSachDotThi,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }
    // Trạng thái rỗng: chưa có đợt thi nào trong hệ thống.
    // Lọc theo chủ đề khi mở từ MH-06 (API vốn đã chỉ trả
    // đợt của các chủ đề mình tham gia).
    final loc = widget.locTopicId;
    final dangMo = loc == null
        ? vm.dangMo
        : vm.dangMo.where((c) => c['topicId'] == loc).toList();
    final sapMo = loc == null
        ? vm.sapMo
        : vm.sapMo.where((c) => c['topicId'] == loc).toList();
    final daKetThuc = loc == null
        ? vm.daKetThuc
        : vm.daKetThuc.where((c) => c['topicId'] == loc).toList();
    final rong = dangMo.isEmpty && sapMo.isEmpty && daKetThuc.isEmpty;
    if (rong) {
      return RefreshIndicator(
        onRefresh: vm.taiDanhSachDotThi,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 96),
            const Center(
              child: Text(
                  loc == null
                      ? 'Chưa có đợt thi nào.'
                      : 'Chủ đề này chưa có đợt thi nào.',
                  style: TextStyle(color: kTextSecondary)),
            ),
            const SizedBox(height: 16),
            _nutTaoDot(context),
          ],
        ),
      );
    }
    // Có dữ liệu: 3 mục theo trạng thái đợt thi.
    return RefreshIndicator(
      onRefresh: vm.taiDanhSachDotThi,
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _nutTaoDot(context),
          const SizedBox(height: 8),
          _tieuDeMuc(textTheme, 'Đang mở'),
          if (dangMo.isEmpty) _dongRong('Chưa có đợt thi nào đang mở.'),
          ...dangMo.map((c) => _TheDotThi(
                dot: c,
                tenChuDe: vm.tenChuDe[c['topicId']] ?? 'Chủ đề',
                mauDemNguoc: kWarning,
                dongDemNguoc: _dongDemNguoc(c),
                nutChinh: 'Vào thi',
                onNutChinh: () => _vaoThi(context, c),
              )),
          const SizedBox(height: 16),
          _tieuDeMuc(textTheme, 'Sắp mở'),
          if (sapMo.isEmpty) _dongRong('Chưa có đợt thi nào sắp mở.'),
          // Đợt sắp mở chưa có nút (theo Figma).
          ...sapMo.map((c) => _TheDotThi(
                dot: c,
                tenChuDe: vm.tenChuDe[c['topicId']] ?? 'Chủ đề',
                mauDemNguoc: kPrimary,
                dongDemNguoc: _dongDemNguoc(c),
              )),
          const SizedBox(height: 16),
          _tieuDeMuc(textTheme, 'Đã kết thúc'),
          if (daKetThuc.isEmpty) _dongRong('Chưa có đợt thi nào kết thúc.'),
          ...daKetThuc.map((c) => _TheDotThi(
                dot: c,
                tenChuDe: vm.tenChuDe[c['topicId']] ?? 'Chủ đề',
                dongDemNguoc: _dongDemNguoc(c),
                nutChinh: 'Xem kết quả',
                laNutPhu: true,
                onNutChinh: () => Navigator.pushNamed(context, '/mh18',
                    arguments: {
                      'contestId': c['id'],
                      'tongSoCau': (c['questionIds'] as List).length,
                      'tenDot': c['title'],
                    }),
              )),
        ],
      ),
    );
  }

  Widget _nutTaoDot(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () => _moFormTaoDot(context),
      icon: const Icon(Icons.add),
      label: const Text('Tạo đợt thi mới'),
    );
  }

  /// Mở form tạo đợt thi; tạo thành công thì tải lại danh sách
  /// để đợt mới hiện ngay.
  Future<void> _moFormTaoDot(BuildContext context) async {
    final vm = context.read<DotThiViewModel>();
    final tao = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
          builder: (_) =>
              _TaoDotThiScreen(vm: vm, topicIdCoSan: widget.locTopicId)),
    );
    if (tao == true) {
      await vm.taiDanhSachDotThi();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã mở đợt thi mới')),
      );
    }
  }

  Widget _tieuDeMuc(TextTheme textTheme, String ten) {
    return Text(ten,
        style: textTheme.titleMedium?.copyWith(color: kTextPrimary));
  }

  Widget _dongRong(String noiDung) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(noiDung, style: const TextStyle(color: kTextSecondary)),
    );
  }

  /// Vào thi 1 đợt (T28): gọi API vào thi — API tạo lượt làm + trả đề.
  /// Thành công thì sang MH-09 kèm lượt làm đã tạo sẵn (attemptId + đề
  /// + giờ đóng đợt qua arguments dạng Map); lỗi (đợt chưa mở, đã vào
  /// rồi — mỗi tài khoản 1 lượt) thì hiện thông báo của server.
  /// Quay lại MH-17 sau khi nộp/thoát: tải lại danh sách để cập nhật
  /// số người đã vào + trạng thái đợt.
  Future<void> _vaoThi(BuildContext context, Map<String, dynamic> c) async {
    final vm = context.read<DotThiViewModel>();
    try {
      final data = await vm.vaoThi(c['id'] as String);
      if (!context.mounted) return;
      await Navigator.pushNamed(context, '/mh09', arguments: {
        'contestAttemptId': data['attemptId'],
        'contestQuestions': data['questions'],
        'contestCloseAt': c['closeAt'],
      });
      await vm.taiDanhSachDotThi();
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Không vào thi được. Kiểm tra API local đã chạy chưa.')));
    }
  }
}

/// Thẻ 1 đợt thi: tên + chủ đề · số câu · số người đã vào + đếm ngược
/// + nút toàn chiều rộng (Vào thi / Xem kết quả — hoặc không có nút).
class _TheDotThi extends StatelessWidget {
  const _TheDotThi({
    required this.dot,
    required this.tenChuDe,
    required this.dongDemNguoc,
    this.mauDemNguoc,
    this.nutChinh,
    this.laNutPhu = false,
    this.onNutChinh,
  });

  final Map<String, dynamic> dot;
  final String tenChuDe;
  final String dongDemNguoc;
  // Màu đếm ngược theo Figma: cam (đang mở) / tím (sắp mở).
  final Color? mauDemNguoc;
  final String? nutChinh;
  final bool laNutPhu;
  final VoidCallback? onNutChinh;

  @override
  Widget build(BuildContext context) {
    final soCau = (dot['questionIds'] as List).length;
    final soNguoi = dot['enteredCount'] as int? ?? 0;
    return Card(
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      shape: _vienThe(),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(dot['title'] as String? ?? '',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: kTextPrimary)),
            Text('$tenChuDe · $soCau câu · $soNguoi người đã vào',
                style: const TextStyle(color: kTextSecondary)),
            if (dongDemNguoc.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(dongDemNguoc,
                  style: TextStyle(color: mauDemNguoc ?? kTextSecondary)),
            ],
            if (nutChinh != null) ...[
              const SizedBox(height: 12),
              if (laNutPhu)
                OutlinedButton(
                  onPressed: onNutChinh,
                  child: Text(nutChinh!),
                )
              else
                ElevatedButton(
                  onPressed: onNutChinh,
                  child: Text(nutChinh!),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Dòng đếm ngược theo trạng thái đợt thi (tính lại mỗi giây nhờ Timer
/// ở _Mh17NoiDungState — chỉ là phép tính giờ, không gọi API).
String _dongDemNguoc(Map<String, dynamic> c) {
  final status = c['status'] as String?;
  if (status == 'OPEN') {
    final dong = DateTime.tryParse(c['closeAt'] as String? ?? '');
    if (dong == null) return '';
    final con = dong.difference(DateTime.now());
    if (con.isNegative) return 'Sắp đóng';
    return 'Còn ${_dinhDangConLai(con)} thì đóng';
  }
  if (status == 'UPCOMING') {
    final mo = DateTime.tryParse(c['openAt'] as String? ?? '');
    if (mo == null) return '';
    final con = mo.difference(DateTime.now());
    if (con.isNegative) return 'Sắp mở';
    return 'Mở sau ${_dinhDangConLai(con)}';
  }
  // CLOSED: hiện giờ đóng của đợt.
  final closeAt = c['closeAt'] as String?;
  return closeAt == null ? '' : 'Đã đóng lúc ${dinhDangNgayGio(closeAt)}';
}

/// Định dạng khoảng thời gian còn lại: "02:15:30" hoặc "1 ngày 04:00".
String _dinhDangConLai(Duration d) {
  final ngay = d.inDays;
  final gio = (d.inHours % 24).toString().padLeft(2, '0');
  final phut = (d.inMinutes % 60).toString().padLeft(2, '0');
  final giay = (d.inSeconds % 60).toString().padLeft(2, '0');
  if (ngay > 0) return '$ngay ngày $gio:$phut';
  return '$gio:$phut:$giay';
}

/// Viền thẻ theo Figma — kBorder #E9E6F7.
ShapeBorder _vienThe() => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: kBorder),
    );

/// Form mở đợt thi mới (chỉ chủ sở hữu chủ đề): chọn chủ đề
/// của mình, nguồn câu (bộ đề có sẵn / rút ngẫu nhiên từ kho),
/// giờ mở — giờ đóng. Tạo xong pop(true) để MH-17 tải lại.
class _TaoDotThiScreen extends StatefulWidget {
  /// Chủ đề chọn sẵn khi mở từ trang của một chủ đề (MH-06).
  final String? topicIdCoSan;

  const _TaoDotThiScreen({required this.vm, this.topicIdCoSan});

  final DotThiViewModel vm;

  @override
  State<_TaoDotThiScreen> createState() => _TaoDotThiScreenState();
}

class _TaoDotThiScreenState extends State<_TaoDotThiScreen> {
  final _tenController = TextEditingController();
  final _soCauController = TextEditingController(text: '20');
  String? _topicId;
  String _nguon = 'EXAM'; // EXAM | RANDOM_TOPIC
  List<Map<String, dynamic>> _boDe = [];
  String? _examId;
  bool _dangTaiBoDe = false;
  bool _dangTao = false;
  late DateTime _moLuc;
  late DateTime _dongLuc;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _moLuc = now;
    _dongLuc = now.add(const Duration(hours: 1));
    final coSan = widget.topicIdCoSan;
    if (coSan != null &&
        widget.vm.chuDeCuaToi.any((t) => t['id'] == coSan)) {
      _chonChuDe(coSan);
    } else if (widget.vm.chuDeCuaToi.isNotEmpty) {
      _chonChuDe(widget.vm.chuDeCuaToi.first['id'] as String);
    }
  }

  @override
  void dispose() {
    _tenController.dispose();
    _soCauController.dispose();
    super.dispose();
  }

  Future<void> _chonChuDe(String topicId) async {
    setState(() {
      _topicId = topicId;
      _examId = null;
      _boDe = [];
      _dangTaiBoDe = true;
    });
    // Tên đợt gợi ý theo chủ đề, người dùng sửa được.
    final ten = widget.vm.tenChuDe[topicId] ?? '';
    if (_tenController.text.isEmpty && ten.isNotEmpty) {
      _tenController.text = 'Đợt thi $ten';
    }
    try {
      final ds = await widget.vm.taiBoDeCuaChuDe(topicId);
      if (!mounted) return;
      setState(() {
        _boDe = ds;
        _dangTaiBoDe = false;
        if (ds.isNotEmpty) _examId = ds.first['id'] as String;
      });
    } on ApiException {
      if (!mounted) return;
      setState(() => _dangTaiBoDe = false);
    }
  }

  Future<void> _chonThoiGian(bool laGioMo) async {
    final hienTai = laGioMo ? _moLuc : _dongLuc;
    final ngay = await showDatePicker(
      context: context,
      initialDate: hienTai,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (ngay == null || !mounted) return;
    final gio = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(hienTai),
    );
    if (gio == null || !mounted) return;
    setState(() {
      final chon =
          DateTime(ngay.year, ngay.month, ngay.day, gio.hour, gio.minute);
      if (laGioMo) {
        _moLuc = chon;
      } else {
        _dongLuc = chon;
      }
    });
  }

  void _bao(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _bamTao() async {
    final ten = _tenController.text.trim();
    if (_topicId == null) {
      _bao('Bạn chưa có chủ đề nào do mình tạo để mở đợt thi');
      return;
    }
    if (ten.isEmpty) {
      _bao('Chưa nhập tên đợt thi');
      return;
    }
    if (!_dongLuc.isAfter(_moLuc)) {
      _bao('Giờ đóng phải sau giờ mở');
      return;
    }
    final Map<String, dynamic> source;
    if (_nguon == 'EXAM') {
      if (_examId == null) {
        _bao('Chủ đề chưa có bộ đề nào — chọn Rút ngẫu nhiên từ kho');
        return;
      }
      source = {'type': 'EXAM', 'examId': _examId};
    } else {
      final n = int.tryParse(_soCauController.text) ?? 0;
      if (n <= 0) {
        _bao('Số câu rút ngẫu nhiên phải lớn hơn 0');
        return;
      }
      source = {'type': 'RANDOM_TOPIC', 'questionCount': n};
    }
    setState(() => _dangTao = true);
    try {
      await widget.vm.taoDotThi(
        topicId: _topicId!,
        title: ten,
        openAt: _moLuc,
        closeAt: _dongLuc,
        source: source,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _dangTao = false);
      _bao(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _dangTao = false);
      _bao('Không mở được đợt thi. Kiểm tra API local đã chạy chưa.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final chuDe = widget.vm.chuDeCuaToi;
    return Scaffold(
      appBar: AppBar(title: const Text('Tạo đợt thi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (chuDe.isEmpty)
            const Text(
              'Bạn chưa có chủ đề nào do mình tạo. '
              'Chỉ chủ sở hữu chủ đề mới mở được đợt thi.',
              style: TextStyle(color: kTextSecondary),
            )
          else ...[
            const Text('Chủ đề',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _topicId,
              items: [
                for (final t in chuDe)
                  DropdownMenuItem(
                    value: t['id'] as String,
                    child: Text(t['name'] as String? ?? ''),
                  ),
              ],
              onChanged: (v) {
                if (v != null) _chonChuDe(v);
              },
            ),
            const SizedBox(height: 16),
            const Text('Tên đợt thi',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            TextField(
              controller: _tenController,
              decoration:
                  const InputDecoration(hintText: 'Ví dụ: Đợt thi giữa kỳ'),
            ),
            const SizedBox(height: 16),
            const Text('Nguồn câu hỏi',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'EXAM', label: Text('Bộ đề có sẵn')),
                ButtonSegment(
                    value: 'RANDOM_TOPIC', label: Text('Rút ngẫu nhiên')),
              ],
              selected: {_nguon},
              onSelectionChanged: (s) => setState(() => _nguon = s.first),
            ),
            const SizedBox(height: 12),
            if (_nguon == 'EXAM') ...[
              if (_dangTaiBoDe)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Đang tải bộ đề...',
                      style: TextStyle(color: kTextSecondary)),
                )
              else if (_boDe.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Chủ đề này chưa có bộ đề nào.',
                      style: TextStyle(color: kTextSecondary)),
                )
              else
                DropdownButtonFormField<String>(
                  value: _examId,
                  items: [
                    for (final e in _boDe)
                      DropdownMenuItem(
                        value: e['id'] as String,
                        child: Text(
                            '${e['title'] ?? ''} · ${e['questionCount'] ?? 0} câu'),
                      ),
                  ],
                  onChanged: (v) => setState(() => _examId = v),
                ),
            ] else ...[
              TextField(
                controller: _soCauController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Số câu rút ngẫu nhiên'),
              ),
            ],
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Giờ mở'),
              subtitle: Text(dinhDangNgayGio(_moLuc.toIso8601String())),
              trailing: const Icon(Icons.schedule),
              onTap: () => _chonThoiGian(true),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Giờ đóng'),
              subtitle: Text(dinhDangNgayGio(_dongLuc.toIso8601String())),
              trailing: const Icon(Icons.schedule),
              onTap: () => _chonThoiGian(false),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _dangTao ? null : _bamTao,
              child: Text(_dangTao ? 'Đang mở đợt...' : 'Mở đợt thi'),
            ),
          ],
        ],
      ),
    );
  }
}
