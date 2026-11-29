/// MH-09 — Làm bài.
/// Luồng: L2 (Làm bài thường); L6/L7 khi thi đấu (đối kháng / đợt thi).
/// Vào từ: MH-02 Trang chủ (Trả lời ngay) / MH-08 Chi tiết bộ đề (Bắt đầu)
///   kèm examId qua arguments; mở trực tiếp từ menu preview thì dùng đề
///   mẫu 'exam_giuaky'. MH-09 tự tạo lượt làm khi mở (T22) — chỉ 1 chỗ
///   duy nhất tạo lượt làm, nút ngoài màn chỉ điều hướng kèm examId.
/// Đi tiếp tới: MH-09b Hộp thoại nộp bài (bấm Nộp bài) → MH-10 Kết quả;
///   đủ 5 vi phạm → hộp "Bài đã tự nộp" → MH-10 (trạng thái bị nộp
///   cưỡng bức, không điểm).
/// Không có thanh dưới (theo Figma).
/// Chức năng thật: T22 nối chống gian lận (đếm rời app + tự nộp đủ 5 lần);
///   T23 hiện câu hỏi thật từ API + chọn đáp án + chuyển câu (phục vụ
///   nộp bài — câu hỏi phát từ server KHÔNG kèm đáp án đúng/giải thích).
///   T21: đồng hồ đếm ngược chạy thật (theo durationMinutes của đề) +
///   hết giờ tự nộp + đo thời gian từng câu để tính thưởng tốc độ.
///   Tip/Trợ giúp vẫn mock.
///   T21 là task làm bài (thẻ Trello "T21 — Làm bài: timer + nộp +
///   chấm", hạn 23/11 21:00) — MH-09 thuộc T21, còn MH-16 (đối kháng)
///   và MH-17 (đợt thi) chỉ là điểm VÀO MH-09, không phải task làm MH-09.
///   T28: nhận lượt làm đã tạo sẵn từ đợt thi khung giờ — MH-17 gọi
///   API vào thi trước rồi truyền attemptId + đề + giờ đóng đợt qua
///   arguments dạng Map; MH-09 không tự tạo lượt làm trong trường hợp
///   này, đồng hồ đếm tới giờ đóng đợt thi.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../services/api_client.dart';
import '../viewmodels/exam_attempt_viewmodel.dart';
import '../services/sound_service.dart';
import 'mh09b_hop_thoai_nop_bai_screen.dart';

class Mh09LamBaiScreen extends StatefulWidget {
  const Mh09LamBaiScreen({super.key});

  @override
  State<Mh09LamBaiScreen> createState() => _Mh09LamBaiScreenState();
}

class _Mh09LamBaiScreenState extends State<Mh09LamBaiScreen>
    with WidgetsBindingObserver {
  // Đánh dấu đã rời app, để khi quay lại mới đếm 1 lần.
  bool _daRoiApp = false;
  // Trợ giúp (nối API helpers có sẵn): panel đang mở hay
  // không, phương án bị 50:50 loại theo từng câu, Tip đã xem,
  // Khiên đã bật.
  bool _moPanelTroGiup = false;
  final Map<String, Set<int>> _anPhuongAn = {};
  final Map<String, String> _tipDaXem = {};
  bool _daBatKhien = false;
  bool _dangDungTroGiup = false;
  // Lượt đợt thi khung giờ (mỗi tài khoản chỉ 1 lượt): nút
  // Quay lại bị chặn kèm cảnh báo khi đang làm dở, tránh rời
  // lặng lẽ rồi mất lượt (API chặn vào lại ALREADY_ENTERED).
  bool _laDotThi = false;
  bool _choPhepThoat = false;
  // Vị trí câu đang xem trong danh sách đề (0 = câu đầu).
  int _cauHienTai = 0;
  // Đồng hồ đếm ngược (T21): tick mỗi giây để hiện giờ còn lại + đo
  // thời gian từng câu + phát hiện hết giờ để tự nộp.
  Timer? _dongHo;
  // Đang tự nộp do hết giờ — chặn tick tiếp theo nộp trùng.
  bool _dangTuNop = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Tạo lượt làm khi vào màn. examId lấy từ arguments (mở từ nút
    // "Trả lời ngay"/"Bắt đầu"); mở trực tiếp từ menu thì dùng đề mẫu.
    // Lưu ý: hot restart (R) chạy lại initState nên tạo lượt làm mới —
    // lượt làm dở (IN_PROGRESS) không tính vào giới hạn 3 lượt, chỉ lượt
    // đã nộp/bị nộp mới tính, nên test thoải mái; hết 3 lượt đã nộp
    // thì restart API để reset dữ liệu.
    WidgetsBinding.instance.addPostFrameCallback((_) => _batDauLuotLam());
  }

  @override
  void dispose() {
    _dongHo?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Bắt đầu lượt làm khi vào màn. Hai đường vào:
  /// - Đề thường: arguments là examId (String) — MH-09 tự tạo lượt làm
  ///   qua API (mở từ menu preview thì dùng đề mẫu 'exam_giuaky').
  /// - Đợt thi (T28): arguments là Map chứa lượt làm MH-17 đã tạo sẵn
  ///   qua API vào thi (contestAttemptId + contestQuestions +
  ///   contestCloseAt) — MH-09 chỉ nhận lại, không tạo lượt mới.
  /// Lỗi (hết lượt, API tắt...) thì hiện SnackBar để biết lý do thay vì
  /// im lặng không đếm được vi phạm.
  Future<void> _batDauLuotLam() async {
    final args = ModalRoute.of(context)?.settings.arguments;
    try {
      final vm = context.read<ExamAttemptViewModel>();
      if (args is Map && args['contestAttemptId'] != null) {
        _laDotThi = true;
        // Lượt đợt thi: tính số giây còn lại tới giờ đóng đợt để đặt
        // đồng hồ đếm ngược (hết giờ tự nộp như đề thường).
        final dongDot =
            DateTime.tryParse(args['contestCloseAt'] as String? ?? '');
        final conLai = dongDot == null
            ? 30 * 60
            : dongDot.difference(DateTime.now()).inSeconds;
        vm.nhanLuotDotThi(
          attemptIdMoi: args['contestAttemptId'] as String,
          deThi: List<Map<String, dynamic>>.from(
              args['contestQuestions'] as List),
          soGiayConLaiToiDa: conLai,
        );
      } else {
        final daBatDau =
            await _batDauDeThuong(vm, args is String ? args : 'exam_giuaky');
        // Người dùng hủy nhập PIN — đã quay lại màn trước, không chạy
        // đồng hồ nữa.
        if (!daBatDau) return;
      }
      if (!mounted) return;
      // Lượt làm đã bắt đầu — chạy đồng hồ đếm ngược (T21).
      _batDauDongHo();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Không bắt đầu được lượt làm. Kiểm tra API local đã chạy chưa.')));
    }
  }

  /// Bắt đầu lượt làm đề thường. Đề có mã PIN thì API trả PIN_REQUIRED
  /// — hiện hộp nhập PIN rồi thử lại kèm PIN; sai PIN (PIN_INVALID) thì
  /// báo trong hộp và cho nhập lại. Trả về false nếu người dùng bấm Hủy
  /// (đã tự quay lại màn trước).
  Future<bool> _batDauDeThuong(
      ExamAttemptViewModel vm, String examId) async {
    String? pin;
    while (true) {
      try {
        await vm.startAttempt(examId, pin: pin);
        return true;
      } on ApiException catch (e) {
        if (e.errorCode != 'PIN_REQUIRED' && e.errorCode != 'PIN_INVALID') {
          rethrow;
        }
        if (!mounted) return false;
        pin = await _hienHopNhapPin(saiPin: e.errorCode == 'PIN_INVALID');
        if (pin == null) {
          if (mounted) Navigator.of(context).pop();
          return false;
        }
      }
    }
  }

  /// Hộp nhập mã PIN của bộ đề. Trả về PIN người dùng nhập, hoặc null
  /// nếu bấm Hủy.
  Future<String?> _hienHopNhapPin({required bool saiPin}) async {
    final controller = TextEditingController();
    final pin = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        void xacNhan() {
          final value = controller.text.trim();
          if (value.isNotEmpty) Navigator.of(dialogContext).pop(value);
        }

        return AlertDialog(
          title: const Text('Nhập mã PIN'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                saiPin
                    ? 'Mã PIN không đúng. Nhập lại mã PIN của bộ đề nhé.'
                    : 'Bộ đề này yêu cầu mã PIN để bắt đầu làm bài.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                obscureText: true,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Mã PIN',
                ),
                onSubmitted: (_) => xacNhan(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: xacNhan,
              child: const Text('Vào làm bài'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    return pin;
  }

  /// Chạy đồng hồ đếm ngược (T21): tick mỗi giây để cập nhật giờ hiển
  /// thị và tự nộp khi hết giờ. Đồng hồ tính theo giờ thực
  /// (ViewModel.soGiayConLai) nên xoay màn hình hay thoát app rồi quay
  /// lại cũng không chạy sai — thời gian nền vẫn tính như thi thật.
  /// Thời gian từng câu KHÔNG đo ở đây: tick mỗi giây sẽ bỏ sót câu
  /// làm dưới 1 giây, làm server không tính được thưởng tốc độ — đo
  /// bằng mốc giờ vào/rời câu trong ViewModel (chuyenSangCau).
  void _batDauDongHo() {
    _dongHo?.cancel();
    _dangTuNop = false;
    _dongHo = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final vm = context.read<ExamAttemptViewModel>();
      // Lượt làm đã kết thúc (đã nộp / bị nộp) thì dừng đồng hồ.
      if (vm.status != AttemptStatus.inProgress) {
        _dongHo?.cancel();
        return;
      }
      setState(() {}); // cập nhật giờ còn lại trên AppBar.
      if (vm.soGiayConLai <= 0) _hetGioTuNop();
    });
  }

  /// Chuyển sang câu [cauMoi]: báo ViewModel chốt thời gian câu cũ và
  /// bắt đầu tính giờ câu mới (để tính thưởng tốc độ), rồi mới đổi
  /// câu hiển thị.
  void _chuyenCau(int cauMoi) {
    final vm = context.read<ExamAttemptViewModel>();
    vm.chuyenSangCau(vm.questions[cauMoi]['id'] as String);
    setState(() => _cauHienTai = cauMoi);
  }

  /// Hết giờ: phát tiếng chuông, nộp bài ngay (hệ thống tự nộp, không
  /// đợi bấm nút), rồi hiện hộp báo + sang MH-10 với kết quả thật.
  /// Nộp lỗi (mất mạng...) thì ở lại màn + báo lỗi để nộp tay bằng nút
  /// Nộp bài — không để bài làm kẹt ở trạng thái chưa nộp.
  Future<void> _hetGioTuNop() async {
    if (_dangTuNop) return;
    _dangTuNop = true;
    _dongHo?.cancel();
    // T13: tiếng chuông khi hết giờ tự nộp.
    SoundService.instance.playTimeout();
    final vm = context.read<ExamAttemptViewModel>();
    try {
      final ketQua = await vm.submit();
      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: const Text('Hết giờ làm bài'),
          content: const Text('Đã hết thời gian, bài làm đã tự nộp.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Xem kết quả'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.pushNamed(
        context,
        '/mh10',
        arguments: {...ketQua, 'examId': vm.examId},
      );
    } on ApiException catch (e) {
      _dangTuNop = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      _dangTuNop = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Hết giờ nhưng chưa nộp được. Bấm Nộp bài để nộp tay.')));
    }
  }

  /// Định dạng giây còn lại thành "m:ss" (ví dụ 125 → "2:05").
  String _dinhDangConLai(int giay) =>
      '${giay ~/ 60}:${(giay % 60).toString().padLeft(2, '0')}';

  /// Bấm Quay lại giữa lượt đợt thi: cảnh báo chỉ có 1 lượt,
  /// rời là bỏ dở và không vào lại được.
  Future<void> _canhBaoRoiDotThi() async {
    final roi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rời lượt thi?'),
        content: const Text(
          'Đây là đợt thi theo khung giờ — mỗi tài khoản chỉ có '
          '1 lượt. Rời bây giờ lượt thi sẽ bị bỏ dở và bạn không '
          'vào lại được.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Làm tiếp'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: kError),
            child: const Text('Vẫn rời'),
          ),
        ],
      ),
    );
    if (roi == true && mounted) {
      setState(() => _choPhepThoat = true);
      Navigator.pop(context);
    }
  }

  void _baoSnack(String text) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  /// Nút Tip: gọi quyền Gợi Ý Nhẹ (LIGHT_HINT) cho câu đang
  /// làm rồi hiện gợi ý trong hộp thoại. Câu được gợi ý chỉ
  /// tính 80% điểm (luật máy chủ). Đã xem rồi thì mở lại bản
  /// đã lưu, không gọi API lần nữa.
  Future<void> _dungTip() async {
    final vm = context.read<ExamAttemptViewModel>();
    if (vm.status != AttemptStatus.inProgress || vm.questions.isEmpty) {
      return;
    }
    final qid = vm.questions[_cauHienTai]['id'] as String;
    final daCo = _tipDaXem[qid];
    if (daCo != null) {
      _hienTip(daCo);
      return;
    }
    setState(() => _dangDungTroGiup = true);
    try {
      final data = await vm.dungTroGiup('LIGHT_HINT', qid);
      final hint = (data['hint'] as String?)?.trim();
      final text = (hint == null || hint.isEmpty)
          ? 'Câu này chưa có gợi ý.'
          : hint;
      _tipDaXem[qid] = text;
      if (!mounted) return;
      _hienTip(text);
    } on ApiException catch (e) {
      if (mounted) _baoSnack(e.message);
    } catch (_) {
      if (mounted) _baoSnack('Không dùng được Tip. Kiểm tra API đã chạy chưa.');
    } finally {
      if (mounted) setState(() => _dangDungTroGiup = false);
    }
  }

  void _hienTip(String text) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tip gợi ý'),
        content: Text('$text\n\n(Câu này được tính 80% điểm nếu đúng.)'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đã hiểu'),
          ),
        ],
      ),
    );
  }

  /// Các quyền trong panel Trợ giúp (trừ Tip đi đường riêng).
  Future<void> _dungQuyen(String type) async {
    final vm = context.read<ExamAttemptViewModel>();
    if (vm.status != AttemptStatus.inProgress || vm.questions.isEmpty) {
      return;
    }
    final qid = vm.questions[_cauHienTai]['id'] as String;
    setState(() => _dangDungTroGiup = true);
    try {
      final data = await vm.dungTroGiup(type, qid);
      if (!mounted) return;
      if (type == 'FIFTY_FIFTY') {
        final an = (data['hiddenOptions'] as List)
            .map((e) => (e as num).toInt())
            .toSet();
        setState(() => _anPhuongAn[qid] = an);
      } else if (type == 'SAFE_SHIELD') {
        setState(() => _daBatKhien = true);
        _baoSnack('Đã bật Khiên An Toàn: câu sai đầu tiên không tính sai.');
      } else if (type == 'EXTRA_TIME') {
        _baoSnack('Đã cộng thêm 15 giây làm bài.');
      } else if (type == 'CHANGE_QUESTION') {
        setState(() => _anPhuongAn.remove(qid));
        _baoSnack('Đã đổi sang câu khác.');
      }
    } on ApiException catch (e) {
      if (mounted) _baoSnack(e.message);
    } catch (_) {
      if (mounted) {
        _baoSnack('Không dùng được trợ giúp. Kiểm tra API đã chạy chưa.');
      }
    } finally {
      if (mounted) setState(() => _dangDungTroGiup = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final vm = context.read<ExamAttemptViewModel>();

    // Chỉ đếm khi lượt làm còn đang làm dở.
    if (vm.status != AttemptStatus.inProgress) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      // App bị rời khỏi màn hình (bấm Home, chuyển app, khóa máy...).
      // Không đếm ở `inactive` (kéo thanh thông báo, hộp thoại hệ thống)
      // vì đó chỉ là che tạm thời, đếm sẽ oan.
      _daRoiApp = true;
    } else if (state == AppLifecycleState.resumed && _daRoiApp) {
      // Vừa quay lại app sau khi đã rời -> tính 1 lần vi phạm.
      // Đếm khi quay lại chứ không đếm ngay khi rời: để gọi API + hiện
      // cảnh báo luôn trong 1 lần, tránh gọi API lúc app đang nền.
      _daRoiApp = false;
      _xuLyQuayLaiSauKhiRoiApp();
    }
  }

  /// Quay lại sau khi rời app: báo vi phạm lên server rồi hiện hộp cảnh báo.
  /// Đủ 5 lần thì hiện hộp "Bài đã tự nộp" rồi sang MH-10 ở trạng thái
  /// bị nộp cưỡng bức (không điểm). Khi bị nộp cưỡng bức thì KHÔNG gọi
  /// submit() nữa — server đã tự đóng lượt làm.
  Future<void> _xuLyQuayLaiSauKhiRoiApp() async {
    final vm = context.read<ExamAttemptViewModel>();

    final biNopCuongBuc = await vm.reportViolation();
    if (!mounted) return;

    if (biNopCuongBuc) {
      // T13: tiếng chuông khi bị nộp cưỡng bức do rời app đủ 5 lần.
      SoundService.instance.playTimeout();
      await showDialog(
        context: context,
        barrierDismissible:
            false, // bắt buộc bấm nút, không tắt bằng cách khác
        builder: (_) => AlertDialog(
          title: const Text('Bài đã tự nộp'),
          content: const Text(
              'Bạn đã rời bài đủ 5 lần nên bài làm đã tự nộp.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Đã hiểu'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.pushNamed(
        context,
        '/mh10',
        arguments: {'forceSubmitted': true},
      );
    } else {
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Cảnh báo rời bài'),
          content: Text(
              'Bạn đã rời bài ${vm.violations}/5 lần. '
              'Đủ 5 lần bài sẽ tự nộp.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tiếp tục làm bài'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExamAttemptViewModel>();
    final violations = vm.violations;
    const maxViolations = ExamAttemptViewModel.maxViolations;
    final questions = vm.questions;
    final total = questions.length;

    // Đề chưa tải xong (đang gọi API hoặc lỗi): hiện vòng xoay, không
    // hiện câu hỏi giả — tránh nộp nhầm đáp án của câu không có thật.
    if (total == 0) {
      return Scaffold(
        appBar: AppBar(centerTitle: true, title: const Text('Làm bài')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text('Đang tải đề...',
                  style: TextStyle(color: kTextSecondary)),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _batDauLuotLam,
                child: const Text('Tải lại'),
              ),
            ],
          ),
        ),
      );
    }

    // Kẹp vị trí câu trong giới hạn đề (đề mới tải có thể ít câu hơn).
    if (_cauHienTai >= total) _cauHienTai = total - 1;
    final cau = questions[_cauHienTai];
    final questionId = cau['id'] as String;
    final options = List<String>.from(cau['options'] as List);
    final daChon = vm.selectedAnswers[questionId];
    final soCauChuaTraLoi = total - vm.selectedAnswers.length;

    return PopScope(
      canPop: _choPhepThoat ||
          !_laDotThi ||
          vm.status != AttemptStatus.inProgress,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _canhBaoRoiDotThi();
      },
      child: Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text('Câu ${_cauHienTai + 1}/$total'),
        actions: [
          // Đồng hồ đếm ngược thật (T21): giờ còn lại theo
          // durationMinutes của đề; còn dưới 1 phút thì đỏ.
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              children: [
                Icon(Icons.timer_outlined,
                    size: 20,
                    color: vm.soGiayConLai < 60 ? kError : kTextPrimary),
                const SizedBox(width: 4),
                Text(_dinhDangConLai(vm.soGiayConLai),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: vm.soGiayConLai < 60
                            ? kError
                            : kTextPrimary)),
              ],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Thanh tiến trình làm bài — nền kProgressTrack #E4E0F5,
            // phần đã làm tím đặc kPrimary.
            LinearProgressIndicator(
              value: (_cauHienTai + 1) / total,
              color: kPrimary,
              backgroundColor: kProgressTrack,
            ),
            const SizedBox(height: 16),
            Card(
              // Viền thẻ kBorder #E9E6F7.
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                    color: kBorder),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cau['content'] as String,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(color: kTextPrimary)),
                    const SizedBox(height: 4),
                    const Text('Chọn 1 đáp án đúng',
                        style: TextStyle(color: kTextSecondary)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // 4 ô đáp án — màu huy hiệu chữ lấy từ hằng số kOptionColors.
            // Bấm để chọn, đáp án lưu vào ViewModel (nộp ở MH-09b).
            ...List.generate(options.length, (i) {
              // 50:50 đã loại phương án này: không vẽ ô đáp án.
              if ((_anPhuongAn[questionId] ?? const <int>{}).contains(i)) {
                return const SizedBox.shrink();
              }
              return _AnswerOption(
                letter: 'ABCD'[i],
                text: options[i],
                color: kOptionColors[i],
                selected: daChon == i,
                onTap: () {
                  // T13: tiếng tap khi chọn đáp án (trong bài thi chỉ
                  // phát tiếng tap, KHÔNG phát tiếng đúng/sai — quy tắc E5).
                  SoundService.instance.playTap();
                  context.read<ExamAttemptViewModel>().selectAnswer(
                        questionId,
                        i,
                      );
                },
              );
            }),
            const SizedBox(height: 4),
            // Chuyển câu — Figma không vẽ nút này, thêm để làm được đề
            // nhiều câu (task làm bài có thể thay bằng lưới câu hỏi).
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: _cauHienTai > 0
                      ? () => _chuyenCau(_cauHienTai - 1)
                      : null,
                  icon: const Icon(Icons.chevron_left),
                  label: const Text('Câu trước'),
                ),
                TextButton.icon(
                  onPressed: _cauHienTai < total - 1
                      ? () => _chuyenCau(_cauHienTai + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                  label: const Text('Câu sau'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _dangDungTroGiup ? null : _dungTip,
                    // Nút Tip: nền trắng + viền/chữ tím (Figma).
                    style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white),
                    icon: const Icon(Icons.lightbulb_outline),
                    label: const Text('Tip'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => setState(
                        () => _moPanelTroGiup = !_moPanelTroGiup),
                    icon: const Icon(Icons.help_outline),
                    label: const Text('Trợ giúp'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Panel trợ giúp: mở từ nút Trợ giúp, các quyền nối
            // API helpers thật (50:50 / Thêm giờ / Đổi câu /
            // Khiên An Toàn).
            if (_moPanelTroGiup) ...[
              _TroGiupPanel(
                daDung5050: _anPhuongAn.containsKey(questionId),
                daBatKhien: _daBatKhien,
                dangBan: _dangDungTroGiup,
                on5050: () => _dungQuyen('FIFTY_FIFTY'),
                onThemGio: () => _dungQuyen('EXTRA_TIME'),
                onDoiCau: () => _dungQuyen('CHANGE_QUESTION'),
                onKhien: () => _dungQuyen('SAFE_SHIELD'),
              ),
              const SizedBox(height: 12),
            ],
            // Cảnh báo rời bài — số thật từ ViewModel (T22), chỉ hiện khi
            // đã vi phạm ít nhất 1 lần. Figma chỉ vẽ dòng chữ đỏ, không
            // nền, không icon.
            if (violations > 0)
              Text(
                'Đã rời bài $violations/$maxViolations lần — '
                'đủ $maxViolations lần bài sẽ tự nộp',
                style: const TextStyle(
                    color: kError, fontWeight: FontWeight.w700),
              ),
            if (violations > 0) const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => showDialog(
                context: context,
                // Lớp mờ sau dialog #000000 opacity 0.55 (Figma).
                barrierColor: Colors.black.withValues(alpha: 0.55),
                builder: (_) => Mh09bHopThoaiNopBai(
                    unanswered: soCauChuaTraLoi),
              ),
              child: const Text('Nộp bài'),
            ),
          ],
        ),
      ),
    ));
  }
}

/// 1 ô đáp án: huy hiệu chữ màu (A–D) + nội dung; viền màu của đáp án
/// đó (chưa chọn 2px, đang chọn 3px); đáp án đang chọn tô nền tint
/// theo màu của đáp án đó (Figma: B chọn → nền #E3F2FD).
class _AnswerOption extends StatefulWidget {
  const _AnswerOption({
    required this.letter,
    required this.text,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String letter;
  final String text;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_AnswerOption> createState() => _AnswerOptionState();
}

class _AnswerOptionState extends State<_AnswerOption> {
  // T13: hiệu ứng chạm — ô đáp án thu nhỏ nhẹ (0.97) khi đang bấm,
  // trở lại 1.0 khi thả (120ms). Chỉ theo dõi trạng thái bấm, việc
  // chọn đáp án + tiếng tap vẫn ở onTap của ListTile bên trong.
  bool _dangBam = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _dangBam = true),
      onTapUp: (_) => setState(() => _dangBam = false),
      onTapCancel: () => setState(() => _dangBam = false),
      child: AnimatedScale(
        scale: _dangBam ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Card(
      margin: const EdgeInsets.only(bottom: 8),
          color: widget.selected
              ? widget.color.withValues(alpha: 0.12)
              : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
                color: widget.color, width: widget.selected ? 3 : 2),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: widget.color,
              child: Text(widget.letter,
                  style: const TextStyle(color: Colors.white)),
            ),
            title: Text(widget.text,
                style: const TextStyle(color: kTextPrimary)),
            onTap: widget.onTap,
          ),
        ),
      ),
    );
  }
}

/// Panel trợ giúp: 50:50, thêm giờ, đổi câu, khiên an toàn.
/// "Hỏi Cộng Đồng" đã lọc khỏi phạm vi — vẽ DISABLED kèm nhãn "Sắp có".
class _TroGiupPanel extends StatelessWidget {
  final bool daDung5050;
  final bool daBatKhien;
  final bool dangBan;
  final VoidCallback on5050;
  final VoidCallback onThemGio;
  final VoidCallback onDoiCau;
  final VoidCallback onKhien;

  const _TroGiupPanel({
    required this.daDung5050,
    required this.daBatKhien,
    required this.dangBan,
    required this.on5050,
    required this.onThemGio,
    required this.onDoiCau,
    required this.onKhien,
  });

  @override
  Widget build(BuildContext context) {
    // Chip trợ giúp: nền kPrimaryTint #EFECFE + chữ tím.
    return Card(
      // Viền thẻ kBorder #E9E6F7.
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: kBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Trợ giúp',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: kTextPrimary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  backgroundColor: kPrimaryTint,
                  label: const Text('50:50',
                      style: TextStyle(color: kPrimary)),
                  onPressed: (daDung5050 || dangBan) ? null : on5050,
                ),
                ActionChip(
                  backgroundColor: kPrimaryTint,
                  label: const Text('Thêm giờ +15s',
                      style: TextStyle(color: kPrimary)),
                  onPressed: dangBan ? null : onThemGio,
                ),
                ActionChip(
                  backgroundColor: kPrimaryTint,
                  label: const Text('Đổi câu',
                      style: TextStyle(color: kPrimary)),
                  onPressed: dangBan ? null : onDoiCau,
                ),
                ActionChip(
                  backgroundColor: kPrimaryTint,
                  label: const Text('Khiên an toàn',
                      style: TextStyle(color: kPrimary)),
                  onPressed: (daBatKhien || dangBan) ? null : onKhien,
                ),
                // Đã lọc khỏi phạm vi — onPressed null = disabled.
                // Figma: nền xám #E5E7EB + chữ #6E6A8A.
                ActionChip(
                  backgroundColor:
                      kDisabledBg,
                  disabledColor:
                      kDisabledBg,
                  label: const Text('Hỏi Cộng Đồng · Sắp có',
                      style: TextStyle(color: kTextSecondary)),
                  onPressed: null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
