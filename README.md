# Vnedit

Trình chỉnh ảnh Flutter cho Android và iOS. Bản thử nghiệm 0.2 lưu dự án trên thiết bị, không cần đăng nhập, máy chủ, khóa API hay gói trả phí.

![Trang chủ, xem trước bộ lọc và tinh chỉnh ánh sáng](docs/images/vnedit.jpg)

Ảnh giao diện được dựng bằng Flutter widget test trên Linux ở kích thước 390 × 844. Ảnh mẫu và font Be Vietnam Pro được đóng gói sẵn để hoạt động ngoại tuyến. [Nguồn tài nguyên](assets/CREDITS.md).

## Dùng thử

1. Chọn **Chỉnh ảnh** để mở thư viện, **Chụp ảnh** để mở camera hệ thống hoặc **Tách nền AI** để tạo PNG chân dung.
2. Trong **Điều chỉnh**, chạm **Tự động** hoặc kéo các thanh độ sáng, tương phản, bão hòa và độ ấm. Trong **Bộ lọc**, vuốt hàng tên nhóm để xem đủ 6 nhóm, chọn màu và chỉnh cường độ từ 0 đến 100%.
3. **Cắt ảnh** hỗ trợ cắt giữa theo tỷ lệ, xoay và lật. Phóng to bằng hai ngón tay chỉ thay đổi phần xem trước.
4. **Tách nền AI** dùng ML Kit Selfie Segmentation trên máy để chọn người, thay nền bằng màu hoặc giữ nền trong suốt. Công cụ này dành cho ảnh có người.
5. Nhấn **Lưu** để tạo PNG mới trong thư viện. Ảnh nguồn được giữ nguyên. Bản nháp lưu bản sao ảnh và công thức mới nhất trên thiết bị. Xóa nháp để giải phóng dung lượng. Gỡ ứng dụng có thể làm mất bản nháp.

Để thử mà không mở thư viện, chọn một bộ lọc trên trang chủ rồi chọn **Thử trên ảnh mẫu**. Trong trình chỉnh sửa, có thể chạm **Ảnh gốc** để chuyển qua lại hoặc nhấn giữ để so sánh tạm thời. Nút − và + chỉnh từng đơn vị. Khi xoay ngang, bảng công cụ chuyển sang bên cạnh ảnh nếu đủ chỗ.

Chuyển giữa tiếng Việt và tiếng Anh bằng nút ngôn ngữ ở trang chủ.

## 30 bộ lọc ngoại tuyến

Mỗi hàng trong [bảng so sánh màu](docs/images/filters.jpg) dùng cùng một ảnh mẫu. Cột đầu là ảnh gốc, 5 cột còn lại là kết quả ở 100% từ Flutter Canvas.

| Nhóm | Bộ lọc | Gợi ý thử |
|---|---|---|
| Cơ bản | Amber, Jade, Dusk, Mono, Fade | Amber 50% cho nắng chiều |
| Chân dung | Petal, Silk, Peach, Pearl, Latte | Petal 45% cho sắc hồng nhẹ, Pearl 35% cho ánh sáng lạnh |
| Film | Honey, Matcha, Polaroid, Retro 90, Silver | Matcha 60% cho tán lá, Silver cho ảnh đơn sắc ấm |
| Điện ảnh | Riviera, Pine, Slate, Mars, Noir | Riviera 65% cho vùng tối xanh và vùng sáng ấm |
| Du lịch | Aqua, Alpine, Island, Sunset, Hạ Long | Aqua 60% cho biển, Hạ Long 70% cho núi mờ sương |
| Đêm phố | Neon, Cyan, Violet, Tungsten, Midnight | Neon 55% cho bảng đèn, Midnight 75% cho tông xanh trầm |

Chuyển nhóm chỉ thay đổi danh sách xem trước. Chọn **Gốc** trong hàng bộ lọc để bỏ màu và giữ phần chỉnh thủ công. Mã bộ lọc và cường độ lưu cùng bản nháp. Vnedit 0.2 đọc được 5 bộ lọc cũ của 0.1.

## Chạy từ mã nguồn

Công cụ đã dùng: Flutter stable 3.50.4, Dart 3.14.4, JDK 21, Android SDK 36, NDK 28.2.13676358. Cài Clang cùng bộ công cụ C++ trên máy chạy test. iOS cần macOS, Xcode với Swift Package Manager và cấu hình ký cho thiết bị thật.

```sh
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run
```

Android 10+ (API 29) và iOS 16+. Build thử Android arm64 hoặc kiểm tra biên dịch iOS trên Mac:

```sh
flutter build apk --debug --target-platform android-arm64
flutter build ios --debug --no-codesign
```

Chỉ dùng cấu hình ký hiện tại cho phát triển. Cần cấu hình khóa phát hành, định danh ứng dụng và hồ sơ cửa hàng riêng trước khi phân phối.

## Kiến trúc

- `lib/edit.dart` lưu tham số, lịch sử tối đa 100 trạng thái trong phiên và ma trận màu.
- `lib/render.dart` dùng chung Flutter Canvas cho preview và PNG. Ảnh đầu vào cho ML Kit có cạnh dài tối đa 512 px, tệp trung gian được dọn sau khi xử lý.
- `packages/engine` tính histogram bằng C++20, gọi từ Dart qua FFI và build hook. Tự động chỉnh sáng là thuật toán thống kê. Phân vùng người dùng mô hình học máy.
- `lib/projects.dart` lưu ảnh, thumbnail và JSON phiên bản 1 trong thư mục ứng dụng. Không sao chép ảnh cho mỗi thao tác. Khi mở lại, mặt nạ được tính lại khi cần.
- `test/` kiểm tra engine native, hình học, lịch sử, nháp, xử lý điểm ảnh và chuyển ngôn ngữ.

## Giới hạn và bước tiếp theo

Bản này giới hạn cạnh dài ở 2.048 px cho preview và 4.096 px trước khi cắt cho PNG. Chưa có xuất theo ô ở độ phân giải gốc cho ảnh lớn, xuất JPEG, beauty chuyên sâu, camera có bộ lọc trực tiếp, kho mẫu, cộng đồng hay quảng cáo. Chưa tích hợp renderer Metal/Vulkan riêng. Xem [kế hoạch kiểm thử thiết bị](docs/device-qa.md).
