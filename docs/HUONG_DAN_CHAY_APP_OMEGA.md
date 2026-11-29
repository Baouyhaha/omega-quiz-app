# HƯỚNG DẪN CHẠY APP OMEGA — BẢN CHUẨN CHO CẢ NHÓM

Cập nhật: tối 29/11/2026. Áp dụng cho nhánh `main`. Tổng hợp toàn bộ lỗi đã gặp trong buổi chạy thử 29/11 và cách chạy đúng ngay từ đầu để không gặp lại.

## 1. Chuẩn bị

- Flutter 3.50.0 stable; máy ảo Android (Pixel, API 37) hoặc điện thoại thật.
- Node.js để chạy API.
- Hai file cấu hình **không có trên GitHub** (chủ đích, đã chặn bằng .gitignore), nhận từ trưởng nhóm:
  - `google-services.json` — file cấu hình Firebase của app.
  - File khóa dịch vụ Firebase (dạng `omega-quiz-a392d-firebase-adminsdk-....json`) — khóa quản trị của API. **Tuyệt đối không commit lên GitHub, không gửi ra ngoài nhóm.**

## 2. Các bước chạy — làm đúng thứ tự

**Bước 1 — Lấy code mới nhất:**

`git pull origin main`

(Máy chưa có code: `git clone https://github.com/Baouyhaha/omega-quiz-app.git`)

**Bước 2 — Chạy API kèm khóa dịch vụ.** Mở PowerShell tại thư mục `api` của dự án, chạy lần lượt từng lệnh:

`npm install` (chỉ lần đầu tiên)

`$env:FIREBASE_SERVICE_ACCOUNT="<đường dẫn tới file khóa dịch vụ .json>"`

`npm start`

Kiểm tra log phải xuất hiện đủ 2 dòng:

`[firebase] da ket noi project omega-quiz-a392d`

`[firestore] dung du lieu that dang co tren Firestore`

Thiếu 2 dòng này nghĩa là API đang chạy chế độ bộ nhớ tạm — đăng nhập Google sẽ báo "token không hợp lệ". Lưu ý: biến môi trường chỉ có tác dụng trong đúng cửa sổ terminal đã đặt; mở terminal mới phải đặt lại.

**Bước 3 — Đặt file cấu hình vào app:** copy `google-services.json` vào thư mục `android\app\` của dự án. Kiểm tra đúng file của dự án bằng cách mở file và tìm chuỗi `omega-quiz-a392d`.

**Bước 4 — Cài gói và chạy app.** Mở terminal tại thư mục gốc dự án:

`flutter pub get`

`flutter run`

**Bước 5 — Build APK khi cần nộp/demo:**

`flutter build apk --release`

File APK nằm tại `build\app\outputs\flutter-apk\app-release.apk`. Người cài APK không cần cấu hình gì thêm — thông tin Firebase đã đóng gói sẵn trong APK.

## 3. Máy ảo và điện thoại thật

- **Máy ảo Android:** giữ nguyên địa chỉ API trong `lib/core/constants.dart` là `http://10.0.2.2:3000/api/`.
- **Điện thoại thật:** đổi địa chỉ thành `http://<IP LAN của máy tính>:3000/api/`; điện thoại và máy tính phải cùng một mạng WiFi và API phải đang chạy trên máy tính.

## 4. Đăng nhập và kiểm thử

- **Đăng nhập Google:** dùng nút đăng nhập chính. Điều kiện: API chạy kèm khóa (Bước 2) và máy đã có `google-services.json` đúng (Bước 3).
- **Tài khoản dev (kiểm thử):** nút "Vào bằng tài khoản dev (kiểm thử)" ở màn đăng nhập, chỉ dùng khi máy chưa cấu hình Firebase.
- **Kiểm thử khu Admin:** app không có nút tự cấp quyền admin — quyền admin chỉ cấp ở phía máy chủ. Cần test thì báo trưởng nhóm cấp quyền cho tài khoản của mình, sau đó **đăng xuất và đăng nhập lại** để thấy mục "Quản trị nền tảng" trong tab Hồ sơ. Lưu ý: tài khoản admin không xuất hiện trên bảng xếp hạng.

## 5. Bảng tra lỗi đã gặp tối 29/11/2026

| Lỗi hiện ra | Nguyên nhân | Cách xử lý |
|---|---|---|
| Build lỗi thiếu `favorite.dart` / `favorite_service.dart` | Code trên máy cũ hơn main (file được dùng nhưng chưa từng được đẩy lên) | `git pull origin main` — file đã bổ sung trên main |
| Bấm đăng nhập Google báo máy chưa cấu hình Firebase | Thiếu plugin google-services trong cấu hình gradle ở bản cũ | `git pull origin main` — đã sửa trên main |
| Build lỗi "File google-services.json is missing" | Chưa đặt file cấu hình vào app | Làm Bước 3 |
| Đăng nhập Google báo "token không hợp lệ" | API chạy không kèm khóa dịch vụ nên không kiểm chứng được token thật | Làm lại Bước 2, kiểm tra đủ 2 dòng log |
| Trang chủ chào sai tên người khác | Bản cũ dùng tên tạm ghi cứng trong code | `git pull origin main` — đã nối tên thật từ hồ sơ đăng nhập |
| Màn Đối kháng 1-1 trắng trơn, log báo "BoxConstraints forces an infinite width" | Lỗi bố cục nút bấm trong bản cũ của màn đối kháng | `git pull origin main` — đã sửa trên main |
| Nút đăng nhập quay mãi | API chưa chạy, hoặc sai địa chỉ baseUrl | Kiểm tra API đang chạy; máy ảo dùng `10.0.2.2`, điện thoại thật dùng IP LAN. App tự báo lỗi sau 15 giây |

## 6. Kỷ luật chung khi chạy và báo lỗi

- Luôn `git pull origin main` trước khi chạy, kiểm thử hoặc báo lỗi. Phần lớn lỗi tối 29/11 là do chạy bản cũ.
- Không commit `google-services.json` và file khóa dịch vụ. Nếu `git status` hiện hai file này thì dừng lại, không add.
- Khi báo lỗi, gửi kèm đủ 3 thứ: ảnh chụp màn hình lỗi, đoạn log cuối trong terminal `flutter run`, và log của API lúc xảy ra lỗi.
