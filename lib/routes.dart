import 'package:flutter/material.dart';

import 'views/admin_host_screen.dart';
import 'views/khung_dieu_huong_screen.dart';
import 'views/mh01_dang_nhap_screen.dart';
import 'views/mh02_trang_chu_screen.dart';
import 'views/mh03_ho_so_screen.dart';
import 'views/mh04_tim_kiem_screen.dart';
import 'views/mh05_chu_de_screen.dart';
import 'views/mh09_lam_bai_screen.dart';
import 'views/mh10_ket_qua_screen.dart';
import 'views/mh11_xem_lai_screen.dart';
import 'views/mh14_bang_xep_hang_screen.dart';
import 'views/mh15_ban_be_screen.dart';
import 'views/mh16_doi_khang_screen.dart';
import 'views/mh17_dot_thi_screen.dart';
import 'views/mh18_ket_qua_dot_thi_screen.dart';
import 'views/mh22_quan_ly_cau_hoi_screen.dart';
import 'views/mh23_soan_sua_cau_hoi_screen.dart';
import 'views/mh24_import_excel_screen.dart';
import 'views/mh25_tao_sua_bo_de_screen.dart';
import 'views/mh26_cai_dat_bo_de_screen.dart';
import 'views/mh27_thong_ke_chu_de_screen.dart';
import 'views/mh28_danh_sach_goi_screen.dart';
import 'views/mh29_goi_cua_toi_screen.dart';
import 'views/mh31_admin_chi_tiet_tai_khoan_screen.dart';

// Route tap trung cua app chinh (gop 28/11/2026): moi man hinh co
// the dung khong can tham so bat buoc deu dang ky o day, theo dung
// cach dang ky cac ban da dung trong file preview cua minh.
// MH-06, MH-07, MH-08, MH-20, MH-21 nhan Topic/chu de qua constructor nen
// mo bang MaterialPageRoute truc tiep tu man cha (MH-05/MH-07),
// khong dang ky route ten o day.
class AppRoutes {
  static const String khung = '/khung';
  static const String mh01 = '/mh01';
  static const String mh02 = '/mh02';
  static const String mh03 = '/mh03';
  static const String mh04 = '/mh04';
  static const String mh05 = '/mh05';
  static const String mh09 = '/mh09';
  static const String mh10 = '/mh10';
  static const String mh11 = '/mh11';
  static const String mh14 = '/mh14';
  static const String mh15 = '/mh15';
  static const String mh16 = '/mh16';
  static const String mh17 = '/mh17';
  static const String mh18 = '/mh18';
  static const String mh21 = '/mh21';
  static const String mh22 = '/mh22';
  static const String mh23 = '/mh23';
  static const String mh24 = '/mh24';
  static const String mh25 = '/mh25';
  static const String mh26 = '/mh26';
  static const String mh27 = '/mh27';
  static const String mh28 = '/mh28';
  static const String mh29 = '/mh29';
  static const String mh30 = '/mh30';
  static const String mh31 = '/mh31';
  static const String mh32 = '/mh32';
  static const String mh33 = '/mh33';
}

Map<String, WidgetBuilder> appRoutes() {
  return {
    AppRoutes.khung: (_) => const KhungDieuHuongScreen(),
    AppRoutes.mh01: (_) => const Mh01DangNhapScreen(),
    AppRoutes.mh02: (_) => const Mh02TrangChuScreen(),
    AppRoutes.mh03: (_) => const Mh03HoSoScreen(),
    AppRoutes.mh04: (_) => const Mh04TimKiemScreen(),
    AppRoutes.mh05: (_) => const Mh05ChuDeScreen(),
    AppRoutes.mh09: (_) => const Mh09LamBaiScreen(),
    AppRoutes.mh10: (_) => const Mh10KetQuaScreen(),
    AppRoutes.mh11: (_) => const Mh11XemLaiScreen(),
    AppRoutes.mh14: (_) => const Mh14BangXepHangScreen(),
    AppRoutes.mh15: (_) => const Mh15BanBeScreen(),
    AppRoutes.mh16: (_) => const Mh16DoiKhangScreen(),
    AppRoutes.mh17: (_) => const Mh17DotThiScreen(),
    AppRoutes.mh18: (_) => const Mh18KetQuaDotThiScreen(),
    AppRoutes.mh22: (_) => Mh22QuanLyCauHoiScreen(),
    AppRoutes.mh23: (_) => Mh23SoanSuaCauHoiScreen(),
    AppRoutes.mh24: (context) {
      // MH-22 truyen topicId that qua arguments; khong co thi
      // lui ve mac dinh nhu cu.
      final args = ModalRoute.of(context)?.settings.arguments;
      return Mh24ImportExcelScreen(
        topicId: args is String ? args : 'topic_anh',
      );
    },
    AppRoutes.mh25: (_) => const Mh25TaoSuaBoDeScreen(),
    AppRoutes.mh26: (_) => const Mh26CaiDatBoDeScreen(),
    AppRoutes.mh27: (context) {
      final args = ModalRoute.of(context)?.settings.arguments;
      return Mh27ThongKeChuDeScreen(
        topicId: args is String ? args : 'topic_anh',
      );
    },
    AppRoutes.mh28: (_) => const Mh28DanhSachGoiScreen(),
    AppRoutes.mh29: (_) => const Mh29GoiCuaToiScreen(),
    AppRoutes.mh30: (_) => const AdminHostScreen(),
    // MH-31 nhan ma tai khoan qua arguments (theo cach cua Dinh);
    // mo truc tiep khong co arguments thi mac dinh xem tai khoan Danh.
    AppRoutes.mh31: (context) {
      final args = ModalRoute.of(context)?.settings.arguments;
      return Mh31AdminChiTietTaiKhoanScreen(
        accountId: args is String ? args : 'danh',
      );
    },
    AppRoutes.mh32: (_) => const AdminHostScreen(initialIndex: 1),
    AppRoutes.mh33: (_) => const AdminHostScreen(initialIndex: 2),
  };
}
