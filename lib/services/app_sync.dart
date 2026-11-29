import 'dart:async';

import 'package:flutter/foundation.dart';

// AppSync — kênh đồng bộ dữ liệu giữa các tab của khung điều
// hướng. Khung phát sự kiện mỗi khi người dùng chuyển tab; màn
// hình/ViewModel của từng tab tự nghe và tải lại dữ liệu của
// mình. Trước đây các tab chỉ tải một lần lúc mở app (IndexedStack
// giữ các màn sống suốt phiên) nên dữ liệu cũ không tự cập nhật —
// ví dụ lời mời đến sau không hiện ở trang chủ, điểm xếp hạng
// không đổi sau khi thi đấu. Thứ tự tab: 0 Trang chủ, 1 Chủ đề,
// 2 Thi đấu, 3 Xếp hạng, 4 Hồ sơ.
class AppSync {
  AppSync._();
  static final AppSync instance = AppSync._();

  final _controller = StreamController<int>.broadcast();

  /// Luồng sự kiện "tab vừa được chọn" (phát cả khi bấm lại tab
  /// đang chọn — coi như yêu cầu làm mới).
  Stream<int> get onTabSelected => _controller.stream;

  void tabSelected(int index) => _controller.add(index);

  final _dataController = StreamController<void>.broadcast();

  /// Sự kiện "dữ liệu dùng chung vừa thay đổi" — ví dụ đăng ký
  /// gói thuê thành công ở MH-28: trang chủ và hồ sơ nghe để tự
  /// tải lại, tránh mỗi màn một kiểu dữ liệu cũ.
  Stream<void> get onDataChanged => _dataController.stream;

  void notifyDataChanged() => _dataController.add(null);

  /// Số lời mời kết bạn đang chờ — FriendService cập nhật mỗi
  /// lần tải danh sách bạn bè; khung điều hướng và MH-03 nghe
  /// để hiện chấm đỏ thông báo trên tab Hồ sơ và mục Bạn bè.
  final ValueNotifier<int> friendRequestCount = ValueNotifier<int>(0);
}
