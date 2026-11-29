// MOCK: du lieu gia cho MH-33 Admin: Thong ke, theo du lieu
// cua task. Chua noi API — de giai doan chuc nang: app goi API,
// API moi qua Firebase.

import 'package:flutter/material.dart';

/// Mot the thong ke tong o hang tren.
class MockSystemStat {
  const MockSystemStat({
    required this.value,
    required this.label,
    required this.color,
  });

  /// Gia tri, vi du "128".
  final String value;

  /// Nhan, vi du "Tổng tài khoản".
  final String label;

  /// Mau gia tri theo task.
  final Color color;
}

/// 3 the thong ke tong theo task.

/// Mot cot trong bieu do luot lam theo ngay.
class MockChartBar {
  const MockChartBar({
    required this.day,
    required this.value,
    required this.height,
  });

  /// Nhan ngay, vi du "T2".
  final String day;

  /// Gia tri hien tren cot, vi du 18.
  final int value;

  /// Chieu cao cot theo so do task (px). Chieu cao trong task
  /// khong ti le tuyen tinh voi gia tri nen giu nguyen so do.
  final double height;
}

/// 5 cot bieu do theo task.

/// Mot tai khoan gian lan theo task.
class MockCheatAccount {
  const MockCheatAccount({
    required this.name,
    required this.avatarLetter,
    required this.avatarColor,
    required this.violationText,
  });

  /// Ten tai khoan, vi du "An".
  final String name;

  /// Chu cai trong avatar, vi du "A".
  final String avatarLetter;

  /// Mau avatar theo task.
  final Color avatarColor;

  /// Dong vi pham, vi du "12 lần vi phạm".
  final String violationText;
}

/// 1 tai khoan gian lan theo task.
