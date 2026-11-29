// MOCK: du lieu gia cho MH-24 Import Excel, theo du lieu cua task.
// Chua noi API — de giai doan chuc nang: app goi API, API moi qua Firebase.

/// Ten file Excel da chon, theo task.

/// Tien trinh doc file: 0.65 = 65% theo task.

/// So cau hop le / tong so cau, theo task.

/// Mot dong trong bang xem truoc.
class MockPreviewRow {
  const MockPreviewRow({
    required this.label,
    required this.preview,
    required this.valid,
  });

  /// Nhan dong, vi du "Dòng 1".
  final String label;

  /// Noi dung xem truoc, vi du "Đạo hàm của x²...".
  final String preview;

  /// true = hop le (tick xanh), false = loi (X do).
  final bool valid;
}

/// 3 dong xem truoc theo task: 2 dong hop le, 1 dong loi.

/// Cac loi theo dong, theo task.
