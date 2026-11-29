/// MH-02 — Trang chủ.
/// Luồng: L2 (Trang chủ).
/// Vào từ: MH-01 Đăng nhập (sau đăng nhập Google) / thanh dưới mục Trang chủ.
/// Đi tiếp tới: MH-06 Chi tiết chủ đề, MH-28 Danh sách gói (banner dùng thử),
///   MH-04 Tìm kiếm (icon tìm kiếm tạm cạnh avatar — Figma chưa vẽ nút vào,
///   chờ nhóm chốt vị trí chính thức), MH-08 Chi tiết bộ đề (bấm thẻ bộ đề),
///   MH-09 Làm bài (nút "Trả lời ngay" kèm examId).
/// Thanh dưới do shell (khung điều hướng) cấp — màn này không tự gắn nav.
/// Dữ liệu thật từ TrangChuViewModel (API topics/invitations) — nối ở T40.
/// Gói thuê bao (banner dùng thử) chờ task khác — banner hiện giữ số tạm.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/topic.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import 'mh06_chi_tiet_chu_de_screen.dart';
import '../viewmodels/trang_chu_viewmodel.dart';

// Tên người dùng + số ngày dùng thử lấy từ hồ sơ phiên đăng nhập
// (Session.profile do API /auth/login trả về). Trước đây là hằng tạm
// của T40 ("Danh", 3 ngày) — đã nối dữ liệu thật ngày 29/11/2026.
String get _tenNguoiDung {
  final n = (Session.profile?['name'] ?? '').toString().trim();
  return n.isEmpty ? 'bạn' : n;
}

int? get _ngayDungThuConLai {
  final sub = Session.profile?['subscription'];
  if (sub is Map && sub['expiresAt'] != null) {
    final exp = DateTime.tryParse(sub['expiresAt'].toString());
    if (exp != null) {
      final d = exp.difference(DateTime.now()).inDays;
      return d < 0 ? 0 : d;
    }
  }
  return null;
}

class Mh02TrangChuScreen extends StatelessWidget {
  const Mh02TrangChuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<TrangChuViewModel>(
      builder: (context, viewModel, _) {
        final daCoDuLieu = viewModel.chuDeCuaToi.isNotEmpty ||
            viewModel.chuDeCongKhai.isNotEmpty;
        // Chưa có dữ liệu mà đang tải → spinner ở giữa màn.
        if (viewModel.dangTai && !daCoDuLieu) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        // Chưa có dữ liệu mà lỗi → dòng lỗi + nút Thử lại (không để màn trắng).
        if (viewModel.loi != null && !daCoDuLieu) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(viewModel.loi!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: viewModel.taiTrangChu,
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        final textTheme = Theme.of(context).textTheme;
        return Scaffold(
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: viewModel.taiTrangChu,
              child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Chào hỏi + nút tìm kiếm (tạm) + avatar.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text('Xin chào, $_tenNguoiDung',
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleLarge
                              ?.copyWith(color: kTextPrimary)),
                    ),
                    Row(
                      children: [
                        // Điểm vào MH-04 TẠM THỜI — Figma chưa vẽ nút vào,
                        // chờ nhóm chốt vị trí chính thức.
                        IconButton(
                          icon:
                              const Icon(Icons.search, color: kTextPrimary),
                          onPressed: () =>
                              Navigator.pushNamed(context, '/mh04'),
                        ),
                        CircleAvatar(
                          backgroundColor: kPrimary,
                          child: Text(
                              _tenNguoiDung.isEmpty
                                  ? '?'
                                  : _tenNguoiDung[0].toUpperCase(),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Banner gói thuê — bấm "Gia hạn ngay" sang MH-28.
                // Đọc gói thật từ ViewModel (API) để gói vừa mua ở
                // MH-28 hiện đúng ngay, không kẹt ở gói dùng thử.
                if (_bannerGoi(context, viewModel) case final banner?)
                  banner,
                const SizedBox(height: 16),
                // Lời mời chờ — chỉ hiện khi có lời mời, không có thì
                // ẩn hẳn. Tự đồng bộ: tải khi mở app, khi quay lại tab
                // Trang chủ, khi kéo xuống làm mới và sau khi
                // tham gia/từ chối.
                for (final loiMoi in viewModel.loiMoiCho) ...[
                  _TheLoiMoi(
                    key: ValueKey(loiMoi['id']),
                    loiMoi: loiMoi,
                    viewModel: viewModel,
                  ),
                  const SizedBox(height: 16),
                ],
                Text('Chủ đề của tôi',
                    style: textTheme.titleMedium
                        ?.copyWith(color: kTextPrimary)),
                if (viewModel.chuDeCuaToi.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Chưa có chủ đề nào.',
                        style: TextStyle(color: kTextSecondary)),
                  ),
                ...viewModel.chuDeCuaToi.map((t) => _TheChuDe(
                      ten: t.name,
                      thongKe:
                          '${t.questionCount} câu · ${t.examCount} bộ đề · ${t.memberCount} thành viên',
                      nhan: 'Của tôi',
                      onTap: () => _moChiTietChuDe(context, t),
                    )),
                const SizedBox(height: 16),
                Text('Chủ đề công khai nổi bật',
                    style: textTheme.titleMedium
                        ?.copyWith(color: kTextPrimary)),
                if (viewModel.chuDeCongKhai.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Chưa có chủ đề công khai nào.',
                        style: TextStyle(color: kTextSecondary)),
                  ),
                ...viewModel.chuDeCongKhai.map((t) => _TheChuDe(
                      ten: t.name,
                      thongKe:
                          '${t.questionCount} câu · ${t.examCount} bộ đề · ${t.memberCount} thành viên',
                      nhan: 'Công khai',
                      onTap: () => _moChiTietChuDe(context, t),
                    )),

              ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Bấm thẻ chủ đề → mở MH-06 bằng MaterialPageRoute trực tiếp,
  /// truyền đúng Topic đang bấm + token phiên hiện tại. (Trước đây gọi
  /// pushNamed('/mh06') nhưng route này không đăng ký được vì MH-06
  /// nhận Topic qua constructor — bấm vào là văng lỗi không thấy route.
  /// Đã sửa 29/11 theo đợt rà soát điều hướng toàn app.)
  /// Banner gói thuê: ưu tiên dữ liệu API (ViewModel.goiHienTai);
  /// chưa tải kịp thì tạm dùng hồ sơ phiên như trước. Gói trả
  /// phí hiện tên gói + số ngày còn lại thay vì chữ "dùng thử".
  Widget? _bannerGoi(BuildContext context, TrangChuViewModel vm) {
    String? tieuDe;
    var nhan = 'Gia hạn ngay';
    final sub = vm.goiHienTai;
    if (sub != null && sub['planId'] != null && sub['planId'] != 'free') {
      final days = (sub['daysLeft'] as num?)?.toInt();
      if (days != null) {
        if (sub['planId'] == 'trial') {
          tieuDe = 'Gói dùng thử còn $days ngày';
        } else {
          tieuDe = '${sub['planName']} còn $days ngày';
          nhan = 'Gia hạn/Đổi gói';
        }
      }
    }
    if (tieuDe == null && _ngayDungThuConLai != null) {
      tieuDe = 'Gói dùng thử còn $_ngayDungThuConLai ngày';
      nhan = 'Gia hạn ngay';
    }
    if (tieuDe == null) return null;
    return _BannerDungThu(
      tieuDe: tieuDe,
      nhanHanhDong: nhan,
      onGiaHan: () async {
        await Navigator.pushNamed(context, '/mh28');
        vm.taiTrangChu();
      },
    );
  }

  void _moChiTietChuDe(BuildContext context, Topic topic) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Mh06ChiTietChuDeScreen(
          topic: topic,
        ),
      ),
    );
  }

}

/// Thẻ 1 lời mời chờ: tên chủ đề + nút Tham gia / Từ chối.
/// Cả hai nút đều gọi API thật (accept/decline) rồi trang chủ tự
/// tải lại — thẻ biến mất vì lời mời đã xử lý, không phải ẩn tạm.
class _TheLoiMoi extends StatefulWidget {
  const _TheLoiMoi({super.key, required this.loiMoi, required this.viewModel});

  final Map<String, dynamic> loiMoi;
  final TrangChuViewModel viewModel;

  @override
  State<_TheLoiMoi> createState() => _TheLoiMoiState();
}

class _TheLoiMoiState extends State<_TheLoiMoi> {
  bool _dangXuLy = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      color: kSuccessTint,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: kBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bạn được mời vào chủ đề',
                style: TextStyle(color: kTextPrimary)),
            const SizedBox(height: 4),
            Text(widget.loiMoi['topicName'] as String? ?? '',
                style: textTheme.titleMedium?.copyWith(color: kPrimary)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _dangXuLy ? null : _chapNhan,
                    child: _dangXuLy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Tham gia'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _dangXuLy ? null : _tuChoi,
                    child: const Text('Từ chối'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _chapNhan() async {
    setState(() => _dangXuLy = true);
    try {
      await widget.viewModel
          .chapNhanLoiMoi(widget.loiMoi['id'] as String);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _dangXuLy = false);
    }
  }

  Future<void> _tuChoi() async {
    setState(() => _dangXuLy = true);
    try {
      await widget.viewModel.tuChoiLoiMoi(widget.loiMoi['id'] as String);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _dangXuLy = false);
    }
  }
}

/// Banner gói dùng thử — nền kWarningTint #FFF3E0 (vàng cam nhạt).
/// Chữ "Gia hạn ngay" màu cam kWarning theo Figma.
class _BannerDungThu extends StatelessWidget {
  const _BannerDungThu({
    required this.tieuDe,
    required this.nhanHanhDong,
    required this.onGiaHan,
  });

  final String tieuDe;
  final String nhanHanhDong;
  final VoidCallback onGiaHan;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kWarningTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tieuDe,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: kTextPrimary)),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: onGiaHan,
            child: Text('$nhanHanhDong ›',
                style:
                    TextStyle(color: kWarning, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

/// Thẻ 1 chủ đề: tên + thống kê + nhãn (Của tôi / Công khai).
class _TheChuDe extends StatelessWidget {
  const _TheChuDe({
    required this.ten,
    required this.thongKe,
    required this.nhan,
    required this.onTap,
  });

  final String ten;
  final String thongKe;
  final String nhan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Nhãn pill phân màu theo Figma: "Của tôi" nền tím nhạt + chữ tím,
    // "Công khai" nền xanh lá nhạt + chữ xanh lá.
    final laCuaToi = nhan == 'Của tôi';
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: kBorder),
      ),
      child: ListTile(
        title: Text(ten,
            style: const TextStyle(
                color: kTextPrimary, fontWeight: FontWeight.w700)),
        subtitle: Text(thongKe, style: const TextStyle(color: kTextSecondary)),
        trailing: Chip(
          label: Text(nhan,
              style: TextStyle(
                  color: laCuaToi ? kPrimary : kSuccess,
                  fontWeight: FontWeight.w700)),
          backgroundColor: laCuaToi
              ? kPrimaryTint
              : kSuccessTint,
          side: BorderSide.none,
        ),
        onTap: onTap,
      ),
    );
  }
}
