# Vnedit

Ứng dụng Flutter chỉnh ảnh và video cho Android và iOS. Phiên bản thử nghiệm **0.4.0+4** lưu nháp ảnh trên máy. Các công cụ cục bộ hoạt động không cần tài khoản. Chỉ tính năng tạo ảnh trực tuyến trong Studio AI cần dịch vụ bên ngoài.

[Đối chiếu 232 mục Meitu](docs/meitu-coverage.md) · [Hướng dẫn 0.4 và giới hạn](docs/studio-04.md)

[Đối chiếu với 醒图 và các ứng dụng khác, kế hoạch và kết quả](docs/photo-editing-plan.md) · [Các bước thử trên điện thoại](docs/device-qa.md)

<img alt="Trang chủ VNEdit" src="docs/images/home-04.png" width="30%"> <img alt="Chỉnh độ rộng mắt" src="docs/images/eyes-04.png" width="30%"> <img alt="22 tùy chọn chỉnh mắt" src="docs/images/eye-options-04.png" width="30%">

Ảnh chụp từ Flutter widget test trên Linux với khung nhìn 390 × 844. Ảnh mẫu và phông Be Vietnam Pro đi kèm ứng dụng. [Nguồn tài nguyên](assets/CREDITS.md).

## Thử nhanh

Chọn **Chỉnh ảnh** để mở thư viện hoặc chọn một bộ lọc rồi **Thử trên ảnh mẫu**. Trong trình chỉnh ảnh, chạm nút bốn ô góc dưới bên phải để xem 14 nhóm công cụ. Vuốt ngang để xem thêm lựa chọn. Nhấn giữ **Ảnh gốc** để so sánh tạm thời. Dùng nút hoàn tác để bỏ nét gần nhất.

| Bạn muốn làm gì? | Thao tác |
|---|---|
| Bóp mặt, chỉnh dáng | Từ trang chủ vào **Vóc dáng → Đẩy đường viền**. Kéo nhẹ từ ngoài vào để đẩy đường nét. Thử **Bóp nhỏ**, **Phóng to**, **Thu gọn** hoặc **Kéo dài**. Để chỉnh chính xác, chọn **Thu phóng**, dùng hai ngón, rồi **Chỉnh tiếp**. |
| Sửa riêng một người | Vào **Khuôn mặt → Nhận diện khuôn mặt**. Chọn mặt theo thứ tự từ trái sang phải, kiểm tra điểm đánh dấu, chọn hiệu ứng rồi điều chỉnh thanh trượt hoặc chạm **Thử 55%**. Có thể quay về cọ khi máy bỏ sót mặt. |
| Chỉnh da, trang điểm | Chọn **Cọ sửa → Mịn da** để tô từng vùng hoặc dùng các hiệu ứng khuôn mặt như giảm quầng mắt, sáng da, son môi, kẻ mắt, chân mày, phấn mắt và má hồng. Dùng cọ **Xóa vật thể** cỡ nhỏ với các đốm trên da. |
| Xóa vật thể | Tô kín vật trong một nét hoặc chạm **Khoanh vùng** rồi vẽ quanh vật. Cọ lấy màu từ biên vùng chọn, phù hợp với nền ít chi tiết. Khi nền có hoa văn, chọn **Chép vùng**, chạm điểm lấy mẫu rồi tô lên vật. |
| Thay nền | **Tách nền AI** chọn người. Dùng **Sửa viền** với **Giữ lại** và **Xóa nền**. Để tự tách đồ vật, chọn nền **Gốc → Tách thủ công**. Sau đó chọn màu, ảnh nền, mờ nền hoặc trong suốt. |
| Cắt và chỉnh màu | Trong **Cắt ảnh**, chọn tỷ lệ, dùng thanh **Phóng** và kéo ảnh để đổi bố cục. **Căn thẳng** chỉnh góc nghiêng. Dùng **Điều chỉnh**, **Màu HSL**, **Đường cong** và **Hiệu ứng** để tinh chỉnh. |
| Thêm chữ, ảnh, nhãn | Mở **Lớp ảnh**. Chọn lớp, kéo trên ảnh để di chuyển, chỉnh cỡ, góc và độ đậm. Thử chế độ hòa trộn cho lớp ảnh, đổi màu cho chữ và nhãn. Mở **Viền** để tạo khung. |
| Chụp, ghép | **Chụp ảnh** cho xem bộ lọc trước khi chụp, bật lưới, đèn và hẹn giờ. **Ghép ảnh** nhận 2–9 ảnh, có 4 bố cục, 6 tỷ lệ và đổi vị trí bằng cách chạm hai ảnh. **Tiếp tục** gộp bố cục thành một ảnh để chỉnh. |
| Dùng cùng màu cho nhiều ảnh | Mở **Công thức → Lưu màu**. Dùng **Màu đã lưu** để áp dụng lại. **Xuất nhiều ảnh** dùng màu và hiệu ứng hiện tại, bỏ qua nét cọ, mặt, khung cắt, lớp và nền của ảnh nguồn. |
| Lưu và chia sẻ | Nhấn **Lưu**. Chọn PNG để giữ trong suốt hoặc JPEG chất lượng 50–100% với nền trắng ở vùng trong suốt. Chọn cạnh dài tối đa 1.080, 2.048 hoặc 4.096 px, rồi lưu bản sao vào thư viện hoặc mở bảng chia sẻ hệ thống. |

Nháp chứa bản sao ảnh gốc, ảnh phụ và các thao tác đã lưu. Gỡ ứng dụng có thể làm mất nháp. Xóa nháp để giải phóng tệp trong ứng dụng. Tệp ảnh gốc trong thư viện không bị ghi đè.

## 33 bộ lọc ngoại tuyến

[Bảng so sánh màu 0.3](docs/images/filters.jpg) minh họa 30 bộ lọc ban đầu. Mỗi hàng dùng cùng một ảnh mẫu. Cột đầu là ảnh gốc, 5 cột còn lại là kết quả ở 100% từ Flutter Canvas.

| Nhóm | Bộ lọc | Gợi ý thử |
|---|---|---|
| Cơ bản | Amber, Jade, Dusk, Mono, Fade, Phone HDR | Amber 50% cho nắng chiều |
| Chân dung | Petal, Silk, Peach, Pearl, Latte, Milky | Petal 45% cho sắc hồng nhẹ, Pearl 35% cho ánh sáng lạnh |
| Film | Honey, Matcha, Polaroid, Retro 90, Silver, Vandyke | Matcha 60% cho tán lá, Silver cho ảnh đơn sắc ấm |
| Điện ảnh | Riviera, Pine, Slate, Mars, Noir | Riviera 65% cho vùng tối xanh và vùng sáng ấm |
| Du lịch | Aqua, Alpine, Island, Sunset, Hạ Long | Aqua 60% cho biển, Hạ Long 70% cho núi mờ sương |
| Đêm phố | Neon, Cyan, Violet, Tungsten, Midnight | Neon 55% cho bảng đèn, Midnight 75% cho tông xanh trầm |

Chuyển nhóm chỉ thay đổi danh sách xem trước. Chọn **Gốc** trong hàng bộ lọc để bỏ màu và giữ phần chỉnh thủ công. Mã bộ lọc và cường độ lưu cùng bản nháp. Vnedit 0.3 đọc được nháp của 0.2 và 5 bộ lọc cũ của 0.1.

## Chạy từ mã nguồn

Dùng Flutter stable 3.50.4 và Dart 3.14.4. Cấu hình Android dự kiến dùng JDK 21, Android SDK 36 và NDK do Flutter chọn. Cài Clang cùng bộ công cụ C++ trên máy chạy test. iOS cần macOS, Xcode với Swift Package Manager và cấu hình ký cho thiết bị thật.

```sh
flutter doctor -v
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter devices
flutter run
```

Android 10+ (API 29) và iOS 16+. Build thử Android arm64 hoặc kiểm tra biên dịch iOS trên Mac.

```sh
flutter build apk --debug --target-platform android-arm64
flutter build ios --debug --no-codesign
```

Để tạo Android App Bundle cho Google Play, đặt khóa tải lên bên ngoài dự án và cấu hình tệp riêng `android/key.properties` với `storeFile` (đường dẫn tuyệt đối), `storePassword`, `keyAlias` và `keyPassword`. Giữ riêng tệp này, khóa và bản sao dự phòng. Chạy `flutter build appbundle --release`. Phiên bản phát hành dùng định danh `vn.vnedit.vnedit` và yêu cầu khóa tải lên riêng.

Để xuất hình ảnh cho trang cửa hàng, chạy `flutter test test/play_assets_test.dart --dart-define=VNEDIT_PLAY_ASSETS=/đường/dẫn/thư/mục`. Ảnh dùng dữ liệu mẫu và phông chữ của ứng dụng.

## Phát hành Google Play

[Thiết lập GitHub Actions và Codemagic](docs/google-play.md) để tự động ký và tải AAB lên kênh thử nghiệm nội bộ sau khi kiểm tra thành công. Bản phát hành công khai vẫn do chủ tài khoản quyết định trong Play Console.

## Kiến trúc

- `lib/edit.dart` và `lib/operations.dart` lưu tọa độ tương đối, thông số, lớp, nét cọ và tối đa 100 trạng thái lịch sử trong phiên.
- `packages/engine` tính histogram, xử lý điểm ảnh và biến dạng vùng bằng C++20 qua Dart FFI. `lib/stage.dart` gộp các lần kéo thanh trượt, chạy công việc nặng trong isolate và bỏ kết quả cũ khi có thay đổi mới.
- `lib/portrait.dart` dùng ML Kit nhận diện mặt và đường viền, tạo nét chỉnh cục bộ. `lib/render.dart` dùng Selfie Segmentation để tách người. Ảnh phân tích giới hạn lần lượt ở 1.280 và 512 px. Tệp dùng để nhận diện được dọn khi xử lý xong.
- `lib/render.dart` và `lib/composition.dart` dùng chung phép biến đổi, mặt nạ và lớp phủ cho màn hình và tệp xuất.
- `lib/projects.dart` lưu nháp JSON phiên bản 2 và đọc nháp phiên bản 1. Khi mở lại, app tạo lại mặt nạ người khi cần. Các nét sửa viền và chân dung được lưu theo ảnh.
- `lib/editor.dart`, `studio_controls.dart`, `studio_io.dart`, `capture.dart` và `collage.dart` điều khiển các luồng tương tác. Thư mục `test/` chứa kiểm thử engine, điểm ảnh, lưu nháp, plugin mô phỏng và giao diện.

## Giới hạn

Video chưa có nháp. Hãy xuất và lưu trước khi thoát. Dùng **Xem & lưu** để kiểm tra hiệu ứng, nhạc, ghép clip và các chỉnh sửa chỉ chạy khi xuất. Thử trên máy thật trước khi phát hành.

Cạnh dài ảnh xem trước tối đa 2.048 px, ảnh ghép tối đa 3.072 px và ảnh nguồn khi xuất tối đa 4.096 px trước khi cắt. Ảnh nhỏ không tự phóng lớn khi xuất. Độ chính xác của chỉnh mặt phụ thuộc ánh sáng, góc mặt và dữ liệu ML Kit. Khi thiếu đường viền, ứng dụng ước lượng vùng từ các điểm mốc. Chỉnh dáng bằng tay có thể làm cong nền. Xem [những phần còn thiếu và kế hoạch kiểm chứng](docs/photo-editing-plan.md).
