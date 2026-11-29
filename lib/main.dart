import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'routes.dart';
import 'services/api_client.dart';
import 'services/session.dart';
import 'viewmodels/exam_attempt_viewmodel.dart';
import 'viewmodels/tim_kiem_viewmodel.dart';
import 'viewmodels/trang_chu_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase chỉ khởi tạo được khi máy đã có google-services.json
  // (xem docs/T14_HUONG_DAN_CAU_HINH_FIREBASE.md). Chưa có thì app
  // vẫn chạy ở chế độ token dev để kiểm thử giao diện và luồng API.
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Chua khoi tao duoc Firebase: $e');
  }
  await Session.load();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // MultiProvider o day la phan Danh da sua san (T40/T22, truoc do
    // chi boc trong file chay thu rieng cua Danh de test): MH-02 doc
    // TrangChuViewModel, MH-04 doc TimKiemViewModel, MH-09/MH-09b doc
    // ExamAttemptViewModel tu cay widget — thieu 3 provider nay thi
    // app that vao cac man do se loi ProviderNotFound. Cac man dung
    // ViewModel con lai (MH-10, 11, 14, 17, 18) tu boc provider ben
    // trong man nen khong can khai bao o day.
    // Gop vao main.dart ngay 29/11/2026 theo luu y cua Thinh.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => TrangChuViewModel()..taiTrangChu(),
        ),
        ChangeNotifierProvider(
          create: (_) => TimKiemViewModel()..taiDanhSachChuDe(),
        ),
        ChangeNotifierProvider(
          create: (_) => ExamAttemptViewModel(ApiClient()),
        ),
      ],
      child: MaterialApp(
        title: 'Omega Quiz',
        theme: buildAppTheme(),
        routes: appRoutes(),
        initialRoute: Session.daDangNhap ? AppRoutes.khung : AppRoutes.mh01,
      ),
    );
  }
}
