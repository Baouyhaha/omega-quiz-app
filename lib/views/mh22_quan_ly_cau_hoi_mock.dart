// MOCK: du lieu gia cho MH-22 Quan ly cau hoi, theo du lieu cua task.
// Chua noi API — de giai doan chuc nang: app goi API, API moi qua Firebase.

/// Do kho cua mot cau hoi.
enum MockDifficulty { all, easy, medium, hard }

/// Mot cau hoi hien trong danh sach MH-22.
class MockQuestion {
  const MockQuestion({
    required this.number,
    required this.preview,
    required this.difficulty,
  });

  /// So thu tu hien thi, vi du "Câu 1".
  final int number;

  /// Noi dung xem truoc, vi du "Đạo hàm của x² là...".
  final String preview;

  /// Do kho: de / trung binh / kho.
  final MockDifficulty difficulty;

  /// Nhan do kho hien tren huy hieu, theo task.
  String get difficultyLabel {
    switch (difficulty) {
      case MockDifficulty.easy:
        return 'Dễ';
      case MockDifficulty.medium:
        return 'Trung bình';
      case MockDifficulty.hard:
        return 'Khó';
      case MockDifficulty.all:
        return 'Tất cả';
    }
  }
}

/// Tieu de chu de hien o header, theo task.

/// 3 cau hoi theo task (frame MH-22).

/// Truong hop bien de kiem tra giao dien (khong hien mac dinh):
/// noi dung xem truoc rat dai, va noi dung trong.

