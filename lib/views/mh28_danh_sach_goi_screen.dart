import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/uy_theme.dart';
import '../services/api_client.dart';
import '../services/app_sync.dart';
import '../services/session.dart';

// ============================================================
// MH-28 — Danh sách gói thuê
// Luồng: L8 (Gói thuê và vòng đời hết hạn)
// Vào từ: MH-29 (nút Gia hạn/Nâng cấp) / banner ở MH-02, MH-03
// Bố cục: dựng theo mockup Figma MH-28-danh-sach-goi (4 thẻ gói,
//         thẻ 90 ngày có nhãn "Phổ biến nhất", bảng so sánh hạn
//         mức, nút đăng ký theo gói đã chọn dính đáy)
// Dữ liệu THẬT từ API (nối 29/11/2026): GET /plans lấy danh sách
//         gói + giá, GET /me/subscription lấy gói đang dùng,
//         đăng ký qua POST /me/subscription/mock-pay (thanh toán
//         mô phỏng theo quyết định của nhóm — kích hoạt thật,
//         chỉ không trừ tiền). Trước đây màn này ghi cứng giá và
//         báo thành công giả, gói không hề được kích hoạt.
// ============================================================

class Mh28DanhSachGoiScreen extends StatefulWidget {
  const Mh28DanhSachGoiScreen({super.key});

  @override
  State<Mh28DanhSachGoiScreen> createState() => _Mh28DanhSachGoiScreenState();
}

class _Mh28DanhSachGoiScreenState extends State<Mh28DanhSachGoiScreen> {
  bool _dangTai = true;
  String? _loi;
  List<Map<String, dynamic>> _plans = [];
  Map<String, dynamic>? _sub;
  String? _daChonId;
  bool _dangTra = false;

  @override
  void initState() {
    super.initState();
    _tai();
  }

  Future<void> _tai({bool imLang = false}) async {
    if (!imLang) {
      setState(() {
        _dangTai = true;
        _loi = null;
      });
    }
    try {
      final plans = await ApiClient().get('plans') as List<dynamic>;
      final sub =
          await ApiClient().get('me/subscription') as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _plans = plans
            .cast<Map<String, dynamic>>()
            .where((p) => p['id'] != 'free')
            .toList();
        _sub = sub;
        // Mặc định chọn gói 90 ngày (phổ biến nhất) như mockup.
        _daChonId ??= _plans.any((p) => p['id'] == 'p90')
            ? 'p90'
            : (_plans.isNotEmpty ? _plans.last['id'] as String : null);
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
        _loi = 'Không tải được danh sách gói. Kiểm tra API đã chạy chưa.';
        _dangTai = false;
      });
    }
  }

  // Cách hiển thị từng gói theo đúng chữ của mockup Figma; giá và
  // số ngày lấy từ dữ liệu API.
  Map<String, String> _hienThi(Map<String, dynamic> p) {
    final id = p['id'] as String;
    final days = (p['days'] as num?)?.toInt();
    final price = (p['price'] as num?)?.toInt() ?? 0;
    switch (id) {
      case 'trial':
        return {
          'ten': 'Dùng thử 7 ngày',
          'moTa': 'Miễn phí — bỏ mọi hạn mức trong 7 ngày',
          'gia': '',
          'nhan': '',
        };
      case 'p90':
        return {
          'ten': '90 ngày',
          'moTa': 'Tiết kiệm 18.000đ so với gói 30 ngày',
          'gia': _fmtGia(price),
          'nhan': 'Phổ biến nhất',
        };
      case 'p365':
        return {
          'ten': '365 ngày',
          'moTa': 'Gói thuê bao 1 năm',
          'gia': _fmtGia(price),
          'nhan': '',
        };
      default:
        return {
          'ten': days != null ? '$days ngày' : (p['name'] as String? ?? id),
          'moTa': 'Gói thuê bao ${days ?? ''} ngày',
          'gia': price > 0 ? _fmtGia(price) : '',
          'nhan': '',
        };
    }
  }

  static String _fmtGia(int gia) {
    final s = gia.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return '$bufđ';
  }

  Map<String, dynamic>? get _goiDaChon {
    for (final p in _plans) {
      if (p['id'] == _daChonId) return p;
    }
    return null;
  }

  Future<void> _thanhToan() async {
    final chon = _goiDaChon;
    if (chon == null) return;
    final hien = _hienThi(chon);
    final laGiaHan = chon['id'] == _sub?['planId'];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thanh toán mô phỏng'),
        content: Text(
            '${laGiaHan ? 'Gia hạn' : 'Đăng ký'} gói ${hien['ten']} — ${hien['gia']}.\nĐây là thanh toán mô phỏng, không trừ tiền thật.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Thanh toán'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _dangTra = true);
    try {
      final subMoi = await ApiClient().post(
        'me/subscription/mock-pay',
        {'planId': chon['id']},
      ) as Map<String, dynamic>;
      // Đồng bộ hồ sơ phiên để banner trang chủ khớp ngay.
      final prof = Session.profile;
      final tok = Session.token;
      if (prof != null && tok != null) {
        await Session.save(
          token: tok,
          profile: {...prof, 'subscription': subMoi},
        );
      }
      if (!mounted) return;
      setState(() => _dangTra = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Đã kích hoạt ${subMoi['planName']} (thanh toán mô phỏng)')),
      );
      // Báo cho trang chủ + hồ sơ tự tải lại gói mới.
      AppSync.instance.notifyDataChanged();
      await _tai(imLang: true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _dangTra = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _dangTra = false);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thanh toán thất bại, thử lại sau')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_dangTai) {
      return Scaffold(
        appBar: AppBar(title: const Text('Gói thuê')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_loi != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Gói thuê')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_loi!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _tai,
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final chon = _goiDaChon;
    final chonLaTrial = chon?['id'] == 'trial';
    final chonDangDung = chon != null && chon['id'] == _sub?['planId'];
    final String nhanNut;
    if (chon == null) {
      nhanNut = 'Chọn một gói';
    } else if (chonLaTrial) {
      nhanNut =
          chonDangDung ? 'Đang dùng gói này' : 'Gói dùng thử chỉ có khi mới đăng ký';
    } else if (chonDangDung) {
      nhanNut = 'Gia hạn gói ${_hienThi(chon)['ten']}';
    } else {
      nhanNut = 'Đăng ký gói ${_hienThi(chon)['ten']}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Gói thuê')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              children: [
                for (final p in _plans)
                  _TheGoi(
                    goi: _hienThi(p),
                    dangDung: p['id'] == _sub?['planId'],
                    daChon: p['id'] == _daChonId,
                    onTap: () => setState(() => _daChonId = p['id'] as String),
                  ),
                const SizedBox(height: 6),
                const Text('So sánh hạn mức',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Expanded(
                                flex: 3,
                                child: Text('Hạn mức',
                                    style: TextStyle(color: kTextSub))),
                            const Expanded(
                                flex: 2,
                                child: Text('Miễn phí',
                                    style: TextStyle(color: kTextSub))),
                            Expanded(
                              flex: 2,
                              child: Text('Thuê bao',
                                  style: TextStyle(
                                      color: kPrimary,
                                      fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _DongSoSanh('Chủ đề', '1', 'Không giới hạn'),
                        _DongSoSanh('Bộ đề/chủ đề', '2', 'Không giới hạn'),
                        _DongSoSanh('Thành viên/chủ đề', '10', 'Không giới hạn'),
                        _DongSoSanh(
                            'Câu hỏi', 'Không giới hạn', 'Không giới hạn'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (chon == null || chonLaTrial || _dangTra)
                        ? null
                        : _thanhToan,
                    child: _dangTra
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : Text(nhanNut),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Thanh toán mô phỏng — không trừ tiền thật',
                  style: TextStyle(color: kTextSub, fontSize: 13),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TheGoi extends StatelessWidget {
  final Map<String, String> goi;
  final bool dangDung;
  final bool daChon;
  final VoidCallback onTap;

  const _TheGoi({
    required this.goi,
    required this.dangDung,
    required this.daChon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nhan = goi['nhan']!;
    final card = Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        // Viền tím hiện ở gói ĐANG DÙNG và gói ĐANG ĐƯỢC CHỌN —
        // bấm vào thẻ nào là viền chuyển sang thẻ đó ngay.
        side: BorderSide(
            color: (dangDung || daChon) ? kPrimary : Colors.transparent,
            width: 2),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goi['ten']!,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(goi['moTa']!,
                        style:
                            const TextStyle(color: kTextSub, fontSize: 13.5)),
                  ],
                ),
              ),
              if (dangDung)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: kPrimary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('Đang dùng',
                      style: TextStyle(
                          color: kPrimary, fontWeight: FontWeight.w700)),
                )
              else
                Text(
                  goi['gia']!,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: kPrimary),
                ),
            ],
          ),
        ),
      ),
    );
    if (nhan == 'Phổ biến nhất') {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            card,
            Positioned(
              top: -10,
              right: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: kTextMain,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('Phổ biến nhất',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      );
    }
    return card;
  }
}

class _DongSoSanh extends StatelessWidget {
  final String chiTieu;
  final String mienPhi;
  final String thueBao;

  const _DongSoSanh(this.chiTieu, this.mienPhi, this.thueBao);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(chiTieu)),
          Expanded(
              flex: 2,
              child: Text(mienPhi, style: const TextStyle(color: kTextSub))),
          Expanded(
            flex: 2,
            child: Text(thueBao,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: kSuccess)),
          ),
        ],
      ),
    );
  }
}
