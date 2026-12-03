# SmartFridge

Ứng dụng Flutter hỗ trợ quản lý nguyên liệu, nhận diện nguyên liệu từ ảnh bằng Gemini và gợi ý món ăn.

## Hướng dẫn tải mã nguồn và chạy demo Android

### 1. Chuẩn bị môi trường

Cài Flutter SDK, Android Studio và tạo Android Emulator hoặc kết nối điện thoại Android bật USB debugging. Kiểm tra Flutter nhận thiết bị:

```powershell
flutter doctor
flutter devices
```

### 2. Cấu hình Gemini API key cho máy demo

Tạo API key trong Google AI Studio. Sao chép file mẫu thành file cấu hình local ở thư mục gốc project:

```powershell
Copy-Item gemini.env.json.example gemini.env.json
```

Mở `gemini.env.json` và thay placeholder bằng API key của riêng bạn. Giữ đúng một thuộc tính trong file:

```json
{
  "GEMINI_API_KEY": "DAN_KEY_CUA_BAN_VAO_DAY"
}
```

Không nhập key vào `gemini.env.json.example`, không commit hoặc gửi file `gemini.env.json`. File cấu hình thật được `.gitignore` loại khỏi Git; chỉ file mẫu với placeholder được lưu trong repository.

### 3. Chạy demo trên emulator/điện thoại

Từ terminal ở thư mục project:

```powershell
flutter devices
flutter run -d emulator-5554 --dart-define-from-file=gemini.env.json
```

Thay `emulator-5554` bằng ID thiết bị hiển thị từ `flutter devices`. Khi chạy trên điện thoại, cần cho phép camera/thư viện ảnh nếu được hỏi.

Để tạo APK release cho Android:

```powershell
flutter build apk --release --dart-define-from-file=gemini.env.json
```

APK được tạo tại `build/app/outputs/flutter-apk/app-release.apk`.

**Lưu ý bảo mật:** `--dart-define-from-file` giúp tránh ghi key vào mã nguồn/dòng lệnh, nhưng key vẫn được nhúng vào ứng dụng build và có thể bị trích xuất. Chỉ dùng APK này cho demo cá nhân; không chia sẻ công khai. Nếu key bị lộ, hãy thu hồi key cũ và tạo key mới. Ứng dụng thực tế cần gọi Gemini qua backend để giữ key ở máy chủ.

Không có key hoặc không có Internet thì đăng ký, đăng nhập và quản lý nguyên liệu cục bộ vẫn dùng được; nhận diện ảnh và gợi ý món ăn cần kết nối Gemini.

## Phạm vi hiện tại

- Tài khoản, nguyên liệu và công thức được lưu cục bộ bằng SQLite trên thiết bị.
- Mỗi thao tác nguyên liệu/công thức được giới hạn theo `user_id`. Mật khẩu lưu dưới dạng PBKDF2-HMAC-SHA256 có salt riêng.
- Camera/thư viện ảnh dùng `image_picker`; Gemini nhận ảnh để đề xuất nguyên liệu. Người dùng có thể chỉnh danh sách trước khi lưu.
- Có thể thêm, sửa, xóa nguyên liệu; gợi ý món ăn, xem/lưu công thức và mở danh sách công thức đã lưu để xem hoặc xóa.
- Đây là ứng dụng học tập: API key truyền vào Flutter vẫn có thể bị trích xuất từ ứng dụng đã phân phối. Khi triển khai thực tế, hãy gọi Gemini qua backend và xác thực người dùng phía máy chủ.

## Cấu trúc mã nguồn

```text
lib/
  main.dart                       Khởi tạo ứng dụng, theme và trạng thái đăng nhập
  models.dart                     Model UserAccount, Ingredient, Recipe
  data/app_database.dart          SQLite, đăng ký/đăng nhập và truy vấn dữ liệu
  services/gemini_service.dart    Gọi Gemini, phân tích phản hồi AI
  screens/
    login_screen.dart             Màn hình đăng nhập
    registration_screen.dart      Màn hình đăng ký
    home_screen.dart              Điều phối tab, chọn ảnh và thao tác nguyên liệu
    detected_ingredients_screen.dart  Xác nhận/chỉnh sửa kết quả nhận diện
    recipe_suggestions_screen.dart    Gợi ý và lưu công thức
    saved_recipes_screen.dart         Danh sách, chi tiết và xóa công thức đã lưu
  widgets/
    dashboard_tab.dart            Nội dung trang chủ
    ingredient_list.dart          Danh sách, thêm/sửa nguyên liệu
    recipe_details_sheet.dart     Giao diện chi tiết công thức dùng chung
    app_widgets.dart              Widget dùng chung và định dạng số lượng
    auth_brand_header.dart        Logo/tiêu đề dùng ở màn hình xác thực
  utils/form_validators.dart      Hàm kiểm tra dữ liệu biểu mẫu
```

## Đã có và còn cần làm

- Đã có: đăng ký/đăng nhập/đăng xuất cục bộ; lưu mật khẩu dạng hash; thêm, sửa, xóa nguyên liệu; chụp/chọn ảnh, xác nhận kết quả AI; lấy gợi ý Gemini; xem, lưu, xem lại và xóa công thức.
- AI dùng model `gemini-3.5-flash-lite`; service yêu cầu JSON có schema và kiểm tra phản hồi trước khi hiển thị. Cần API key hợp lệ và Internet. Các bài test dùng phản hồi giả lập; cần thử API trực tiếp trên máy demo để xác nhận key/quyền truy cập model.
- Chưa có quên mật khẩu, đồng bộ nhiều thiết bị, backend/xác thực trực tuyến, quản lý hạn sử dụng hoặc dinh dưỡng.
- Chưa chạy thử trên điện thoại vật lý/camera thật trong phiên làm việc này.

## Kiểm tra

```powershell
flutter analyze
flutter test
flutter build apk --release --dart-define-from-file=gemini.env.json
```
