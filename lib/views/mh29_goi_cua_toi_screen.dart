import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/uy_theme.dart';
import '../routes.dart';
import '../services/api_client.dart';
import '../widgets/banner_canh_bao_widget.dart';
import '../widgets/nut_chinh_widget.dart';

// ============================================================
// MH-29 — Gói của tôi
// Luồng: L8 (Gói thuê và vòng đời hết hạn)
// Vào từ: MH-03 (nút Xem gói) / sau khi đăng ký ở MH-28
// Đi tới: MH-28 (nút Gia hạn ngay)
// Bố cục: dựng theo mockup Figma MH-29-goi-cua-toi (thẻ gói đang
//         dùng, banner cảnh báo còn ≤ 7 ngày, danh sách quyền lợi
//         gói thuê bao, nút Gia hạn ngay, ghi chú vòng đời hết hạn)
// Dữ liệu thật: GET /me/subscription + GET /plans (nối lại 29/11 —
// trước đây hiện dữ liệu giả _mockGoiCuaToi)
// Chức năng thật nối ở: UC02 (trạng thái gói), vòng đời hết hạn:
//             cảnh báo 7 ngày, hết hạn thì chủ đề riêng tư bị xóa,
//             chủ đề công khai chuyển sang chỉ-đọc
// ============================================================

// Dữ liệu thật từ API: gói đang dùng (GET /me/subscription) +
// hạn mức của gói đó (GET /plans). Trước đây màn này hiện dữ
// liệu giả ghi cứng — vào xem lúc nào cũng thấy "Gói dùng thử
// còn 7 ngày" dù đã mua gói khác.
class Mh29GoiCuaToiScreen extends StatefulWidget {
  const Mh29GoiCuaToiScreen({super.key});

  @override
  State<Mh29GoiCuaToiScreen> createState() => _Mh29GoiCuaToiState();
}

class _Mh29GoiCuaToiState extends State<Mh29GoiCuaToiScreen> {
  Map<String, dynamic>? _sub;
  Map<String, dynamic>? _plan;
  String? _loi;
  bool _dangTai = true;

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
      final results = await Future.wait([
        ApiClient().get('me/subscription'),
        ApiClient().get('plans'),
      ]);
      final sub = results[0] as Map<String, dynamic>;
      Map<String, dynamic>? plan;
      for (final p in results[1] as List<dynamic>) {
        final m = p as Map<String, dynamic>;
        if (m['id'] == sub['planId']) {
          plan = m;
          break;
        }
      }
      if (!mounted) return;
      setState(() {
        _sub = sub;
        _plan = plan;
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
        _loi = 'Không tải được thông tin gói. Kiểm tra server đã chạy chưa.';
        _dangTai = false;
      });
    }
  }

  String _fmtNgay(String? iso) {
    if (iso == null) return '—';
    final d = DateTime.tryParse(iso);
    if (d == null) return '—';
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  List<String> get _quyenLoi {
    final plan = _plan;
    if (plan == null) return const [];
    final limits = plan['limits'] as Map<String, dynamic>?;
    if (limits == null) {
      return const [
        'Bỏ mọi hạn mức',
        'Tạo không giới hạn chủ đề',
        'Thêm thành viên không giới hạn',
      ];
    }
    String dong(dynamic v, String nhan) =>
        v == null ? 'Không giới hạn $nhan' : 'Tối đa $v $nhan';
    return [
      dong(limits['maxTopics'], 'chủ đề'),
      dong(limits['maxExamsPerTopic'], 'bộ đề mỗi chủ đề'),
      dong(limits['maxMembersPerTopic'], 'thành viên mỗi chủ đề'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gói của tôi')),
      body: _dangTai
          ? const Center(child: CircularProgressIndicator())
          : _loi != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_loi!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _tai,
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                )
              : _noiDung(),
    );
  }

  Widget _noiDung() {
    final sub = _sub!;
    final daysLeft = (sub['daysLeft'] as num?)?.toInt();
    final sapHetHan = daysLeft != null && daysLeft <= 7;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        sub['planName'] as String? ?? '—',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: kPrimary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('Đang dùng', style: TextStyle(color: kPrimary, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  sub['expiresAt'] == null
                      ? 'Không hết hạn'
                      : 'Hết hạn: ${_fmtNgay(sub['expiresAt'] as String?)}',
                  style: const TextStyle(color: kTextSub),
                ),
                if (daysLeft != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Còn $daysLeft ngày',
                    style: const TextStyle(color: kSuccess, fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (sapHetHan) ...[
          const SizedBox(height: 12),
          const BannerCanhBao(
            text: 'Còn ≤ 7 ngày — gia hạn ngay để không mất dữ liệu chủ đề private',
          ),
        ],
        const SizedBox(height: 16),
        const Text('Quyền lợi gói thuê bao', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (final ql in _quyenLoi)
                  ListTile(
                    leading: const Icon(Icons.check_circle_rounded, color: kSuccess),
                    title: Text(ql, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        NutChinh(
          text: 'Gia hạn ngay',
          onPressed: () async {
            await Navigator.pushNamed(context, AppRoutes.mh28);
            _tai();
          },
        ),
        const SizedBox(height: 14),
        const Text(
          'Hết hạn: 7 ngày cảnh báo, sau đó chủ đề private bị xóa, public chuyển chỉ-đọc.',
          textAlign: TextAlign.center,
          style: TextStyle(color: kTextSub, fontSize: 13, height: 1.45),
        ),
      ],
    );
  }
}
