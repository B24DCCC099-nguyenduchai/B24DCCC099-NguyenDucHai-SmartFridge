# SmartFridge

## Giới thiệu

SmartFridge là ứng dụng di động giúp bạn tận dụng những nguyên liệu đang có và tìm ý tưởng cho bữa ăn tiếp theo. Bạn có thể quản lý danh sách nguyên liệu, chụp hoặc chọn ảnh để Gemini nhận diện, chỉnh sửa kết quả, nhận gợi ý món ăn và xem hướng dẫn chế biến.

Ứng dụng được xây dựng bằng Flutter cho mục đích học tập và demo. Tài khoản, nguyên liệu và công thức được lưu cục bộ trên thiết bị bằng SQLite; dữ liệu không đồng bộ giữa các thiết bị. Các tính năng AI cần kết nối Internet và API key Gemini do người dùng tự cấu hình.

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
- Khi thêm thủ công, nguyên liệu cùng tên và đơn vị được cộng dồn số lượng; khi lưu kết quả AI, tên nguyên liệu đã có được bỏ qua. Chỉnh sửa một dòng hiện có không tự gộp dòng khác.
- Công thức đã lưu không bị lặp nếu tên (không phân biệt hoa thường), danh sách nguyên liệu và các bước chế biến đều giống nhau.
- Đây là ứng dụng học tập: API key truyền vào Flutter vẫn có thể bị trích xuất từ ứng dụng đã phân phối. Khi triển khai thực tế, hãy gọi Gemini qua backend và xác thực người dùng phía máy chủ.

## Cấu trúc mã nguồn

```text
lib/
  main.dart                       Khởi tạo ứng dụng, theme và trạng thái đăng nhập
  models.dart                     Model tài khoản, thống kê, nguyên liệu và công thức
  data/
    app_database.dart             SQLite, tài khoản, hồ sơ, nguyên liệu và công thức
  services/
    gemini_service.dart           Gọi Gemini và phân tích phản hồi AI
  screens/
    login_screen.dart             Màn hình đăng nhập
    registration_screen.dart      Màn hình đăng ký, hiện/ẩn mật khẩu
    home_screen.dart              Điều phối tab, chọn ảnh và thao tác nguyên liệu
    account_screen.dart            Hồ sơ, thống kê, chỉnh sửa tên/avatar, đăng xuất
    detected_ingredients_screen.dart  Xác nhận/chỉnh sửa kết quả nhận diện
    recipe_suggestions_screen.dart    Gợi ý và lưu công thức
    saved_recipes_screen.dart         Danh sách, chi tiết và xóa công thức đã lưu
  utils/
    form_validators.dart           Kiểm tra dữ liệu biểu mẫu
  widgets/
    app_widgets.dart               Widget dùng chung và định dạng số lượng
    auth_brand_header.dart         Logo/tiêu đề dùng ở màn hình xác thực
    dashboard_tab.dart             Nội dung trang chủ
    ingredient_list.dart           Danh sách, thêm/sửa nguyên liệu
    recipe_details_sheet.dart      Giao diện chi tiết công thức dùng chung
test/
  app_database_test.dart          Kiểm thử lưu nguyên liệu/công thức và xử lý trùng
  gemini_service_test.dart         Kiểm thử Gemini bằng HTTP giả lập
  widget_test.dart                 Kiểm thử giao diện và luồng thao tác
gemini.env.json.example            Mẫu cấu hình API key (chỉ chứa placeholder)
```

## Đã có

- Đã có: đăng ký/đăng nhập/đăng xuất cục bộ; lưu mật khẩu dạng hash; thêm, sửa, xóa nguyên liệu; chụp/chọn ảnh, xác nhận kết quả AI; lấy gợi ý Gemini; xem, lưu, xem lại và xóa công thức.
- AI dùng model `gemini-3.5-flash-lite`; service yêu cầu JSON có schema và kiểm tra phản hồi trước khi hiển thị. Cần API key hợp lệ và Internet. Các bài test dùng phản hồi giả lập; cần thử API trực tiếp trên máy demo để xác nhận key/quyền truy cập model.
- Trong ứng dụng Fridge Chef AI,tích hợp Google Gemini API (sử dụng model đa phương thức gemini-3.5-flash-lite) thông qua giao thức HTTP REST API từ Flutter.
  Cụ thể luồng hoạt động gồm 3 bước:

* Đầu vào: Người dùng có thể nhập danh sách nguyên liệu, chụp/chọn ảnh thực phẩm trong tủ lạnh bằng image_picker, hoặc đặt câu hỏi nấu ăn tự do.
* Xử lý AI: App đóng gói ảnh (dạng Base64) kèm câu lệnh định hướng (Prompt) gửi trực tiếp lên Gemini API để mô hình nhận diện nguyên liệu, cảnh báo thực phẩm dễ hỏng, đánh giá cân bằng dinh dưỡng và đề xuất công thức nấu ăn phù hợp.
* Lưu trữ & Bảo mật: Kết quả công thức người dùng chọn sẽ được lưu cục bộ vào cơ sở dữ liệu SQLite trên thiết bị để xem lại offline. Về bảo mật, em không hard-code API key trong mã nguồn đẩy lên GitHub mà quản lý qua biến môi trường cục bộ (--dart-define / .env)."

## Kiểm tra

```powershell
flutter analyze
flutter test
flutter build apk --release --dart-define-from-file=gemini.env.json
```
