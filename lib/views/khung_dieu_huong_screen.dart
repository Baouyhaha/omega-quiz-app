import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../services/app_sync.dart';
import '../viewmodels/trang_chu_viewmodel.dart';
import 'mh02_trang_chu_screen.dart';
import 'mh03_ho_so_screen.dart';
import 'mh05_chu_de_screen.dart';
import 'mh14_bang_xep_hang_screen.dart';
import 'mh16_doi_khang_screen.dart';

// ============================================================
// Khung điều hướng chính — thanh dưới 5 mục
// Luồng: khung chứa của L2 (Trang chủ), L4 (Chủ đề), L6 (Thi đấu),
//        L7/L2 (Xếp hạng), L1 (Hồ sơ)
// Tab nào có màn hình thật thì gắn vào đây (đã đủ 5/5 từ đợt
// gộp app chính 28/11/2026).
// Chức năng thật nối ở: T40 (trang chủ), T17 (chủ đề), T29 (xếp hạng)
// ============================================================
class KhungDieuHuongScreen extends StatefulWidget {
  const KhungDieuHuongScreen({super.key});

  @override
  State<KhungDieuHuongScreen> createState() => _KhungDieuHuongScreenState();
}

class _KhungDieuHuongScreenState extends State<KhungDieuHuongScreen> {
  int _tab = 0;

  // Ca 5 tab da gan man that (gop app chinh 28/11/2026). Cac man
  // tu lay token tu phien dang nhap qua ApiClient — khung khong
  // truyen token nua (truoc day ghi cung 'dev:thinh' cho MH-05).
  static const List<Widget> _tabs = [
    Mh02TrangChuScreen(),
    Mh05ChuDeScreen(),
    Mh16DoiKhangScreen(),
    Mh14BangXepHangScreen(),
    Mh03HoSoScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tab, children: _tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          // Quay lại tab Trang chủ = tự đồng bộ lại dữ liệu (lời
          // mời mới, chủ đề mới) — trước đây trang chủ chỉ tải một
          // lần lúc mở app nên lời mời đến sau không hiện.
          if (i == 0) {
            context.read<TrangChuViewModel>().taiTrangChu();
          }
          // Các tab còn lại tự nghe sự kiện này và tải lại dữ
          // liệu của mình (xem AppSync).
          AppSync.instance.tabSelected(i);
          setState(() => _tab = i);
        },
        indicatorColor: kPrimary.withValues(alpha: 0.15),
        // 5 icon outlined theo ma dung chung cua nhom
        // (menu-duoi-5-muc-chia-se-nhom.md, lay tu MH-20/MH-22):
        // muc dang chon van giu icon outlined, chi doi mau + indicator.
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_outlined),
              label: 'Trang chủ'),
          NavigationDestination(
              icon: Icon(Icons.layers_outlined),
              selectedIcon: Icon(Icons.layers_outlined),
              label: 'Chủ đề'),
          NavigationDestination(
              icon: Icon(Icons.emoji_events_outlined),
              selectedIcon: Icon(Icons.emoji_events_outlined),
              label: 'Thi đấu'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_outlined),
              label: 'Xếp hạng'),
          NavigationDestination(
              icon: _IconHoSo(),
              selectedIcon: _IconHoSo(),
              label: 'Hồ sơ'),
        ],
      ),
    );
  }
}


/// Icon tab Hồ sơ kèm chấm đỏ số lời mời kết bạn đang chờ —
/// hiện ngay cả khi đang ở tab khác để người dùng biết có
/// lời mời mới tới.
class _IconHoSo extends StatelessWidget {
  const _IconHoSo();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppSync.instance.friendRequestCount,
      builder: (context, n, _) => Badge(
        isLabelVisible: n > 0,
        label: Text('$n'),
        child: const Icon(Icons.person_outline),
      ),
    );
  }
}
