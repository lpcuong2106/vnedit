# VNEdit 0.4 · Hướng dẫn sử dụng

[Trang chủ](images/home-04.png) · [Chỉnh từng bên mắt](images/eyes-04.png) · [Toàn bộ tùy chọn mắt](images/eye-options-04.png) · [Bảng đối chiếu 232 mục](meitu-coverage.md)

## Chỉnh mắt

1. Chọn **Khuôn mặt** trên trang chủ và chọn ảnh.
2. Chọn **Mắt → Nhận diện khuôn mặt**. Nếu có nhiều người, chọn số mặt theo thứ tự từ trái sang phải của ảnh nguồn.
3. Nhấn mũi tên xuống ở cuối hàng công cụ để xem 22 tùy chọn. Chọn **Chiều ngang**, rồi chọn **Hai bên**, **Trái ảnh** hoặc **Phải ảnh**. Trái và phải tính theo ảnh nguồn trước khi xoay hoặc lật.
4. Dùng thanh trượt để thử mức thay đổi, hoặc nút cộng và trừ để điều chỉnh từng đơn vị. Biểu tượng đặt lại đưa tác động đang chọn về 0. Các thay đổi cho hai bên và từng bên được lưu riêng và có thể cộng dồn.
5. Giữ **Ảnh gốc** để so sánh. Nhấn **Lưu** để xuất bản sao. Nếu mở lại bản nháp, nhận diện lại để tiếp tục chỉnh đúng khuôn mặt.

| Vùng | Số lựa chọn | Ví dụ |
|---|---:|---|
| Chỉnh nhanh | 7 | Tự nhiên, Đào ngọt, Mắt tươi, Da & môi |
| Mắt | 22 | Kích thước, chiều ngang, độ mở, khoảng cách, cao thấp, độ nghiêng, khóe trong, đuôi mắt, mí trên, mí dưới, tròng mắt, mắt sáng, quầng thâm, nhăn đuôi mắt, bọng mắt cười, màu mắt, đốm sáng, kẻ mắt, phấn mắt, lông mi, mascara, nếp mí |
| Da | 11 | Mịn da, săn chắc, giảm dầu, tông da, nếp trán |
| Dáng mặt | 13 | Độ dài, thon mặt, cằm, thái dương, góc hàm |
| Chân mày | 10 | Mày ngang, cánh cung, màu, độ cong, độ dày, khoảng cách |
| Mũi | 6 | Cánh mũi, sống mũi, nâng mũi, độ rộng, đầu mũi, chiều dài |
| Môi & răng | 11 | Son lì, lòng môi, độ đầy, môi trên, môi dưới, trắng răng |
| Trang điểm | 5 | Kem nền, má hồng, tạo khối, bắt sáng, tàn nhang |
| Tóc | 8 | Màu tóc, chân tóc, gẩy sáng, phồng đỉnh, độ dày, viền trán, độ bóng, mái thưa |

Các công cụ trên dùng tọa độ mặt và nét chỉnh cục bộ. Độ chính xác phụ thuộc ánh sáng, góc chụp và đường viền do ML Kit trả về. Tóc là vùng ước lượng quanh đầu. Có thể dùng cọ để xử lý chi tiết. Các thay đổi hình dạng là phép biến đổi ảnh 2D.

## Vóc dáng, máy ảnh và ảnh ghép

- **Vóc dáng** nhận diện một người nhìn rõ vai và hông. Chỉnh thon dáng, eo, đường cong, chiều cao, cổ, vai, bắp tay, cơ bắp, dài chân, thon chân hoặc dáng đứng. Khi thiếu khớp, chọn **Đẩy đường viền**. Khóa nền dùng mặt nạ chân dung và có thể để lại viền ở mức chỉnh mạnh.
- **Chụp ảnh** có bộ lọc, ba lựa chọn làm đẹp, sao bám theo mặt và vẽ tay. Máy ảnh hiển thị gần đúng theo vùng mặt. Sau khi chụp, VNEdit nhận diện lại trên ảnh gốc. Thiết bị không hỗ trợ luồng hình ảnh có thể chỉ áp dụng hiệu ứng sau khi chụp.
- **Ghép ảnh** nhận 2–9 ảnh. Tự xếp chọn tỷ lệ và bố cục giảm phần ảnh bị cắt. Chọn **Liền mạch** để đưa khoảng cách và bo góc về 0. Sau khi nhấn **Tiếp tục**, bố cục thành một ảnh phẳng.
- **Cắt ảnh** có tỷ lệ tự do, căn thẳng và phối cảnh hai chiều. Kiểm tra đường chân trời sau khi tự cân vì thuật toán dựa vào các cạnh có độ tương phản cao.
- **Công thức** có các mẫu, gợi ý theo ánh sáng và màu ảnh, lưu màu, xuất nhiều ảnh và chuyển tệp công thức JSON.

## Video

Chọn **Video** trên trang chủ để nhập hoặc quay. Một clip 3 giây là tệp video ngắn. Chế độ này không tạo Live Photo của Apple.

- Chọn từng đoạn để cắt hai đầu, đổi tốc độ hoặc âm lượng gốc. Thêm video hoặc một ảnh tĩnh 3 giây, thay đổi thứ tự và chọn chuyển cảnh giữa các đoạn.
- Chọn bộ lọc, công thức ảnh, chữ, nhãn, hiệu ứng hoặc nhạc từ tệp trên máy mà bạn có quyền sử dụng. Bản xem nhanh hiển thị đoạn đang chọn. Nhấn **Xem & lưu** để xem toàn bộ bản dựng với âm thanh và hiệu ứng, sau đó chọn lưu hoặc chia sẻ.
- Chỉnh nét, làm đẹp, chỉnh dáng và các công thức cần xử lý điểm ảnh dùng chế độ từng khung hình. Giới hạn tổng thời lượng sau cắt và đổi tốc độ là 12 giây, cạnh dài tối đa 720 px, 12 khung hình/giây. Khuôn mặt được nhận diện độc lập ở từng khung hình, có thể nhấp nháy khi di chuyển nhanh. Bản dựng thông thường xuất MP4 tối đa 30 khung hình/giây.
- Video chưa lưu nháp giữa các phiên. Lưu trước khi rời màn hình. Độ phân giải, codec, ảnh xoay, âm thanh và quyền thư viện cần thử trên cả hai nền tảng di động.

## Studio AI và dữ liệu

**Cứu ảnh tối**, **Phục hồi nét**, **Truyện tranh** và **Ảnh thẻ 3×4** chạy cục bộ. Ảnh thẻ cần được kiểm tra theo yêu cầu của cơ quan tiếp nhận.

Tạo ảnh trực tuyến cần dịch vụ hỗ trợ giao thức Images Edits. Mặc định dùng địa chỉ `https://api.openai.com/v1/images/edits` và mô hình `gpt-image-1`. Có thể thay địa chỉ và mô hình trong hộp thoại hoặc qua `--dart-define=VNEDIT_IMAGE_URL=...` và `--dart-define=VNEDIT_IMAGE_MODEL=...`. Khi phân phối ứng dụng, dùng máy chủ của bạn để quản lý quyền, chi phí và thông tin xác thực. Tránh đóng gói khóa dịch vụ vào ứng dụng.

- Xem yêu cầu, dịch vụ và điều khoản trước khi đồng ý. Chỉ nhấn **Gửi ảnh** khi có quyền sử dụng ảnh. Nhà cung cấp có thể tính phí và lưu dữ liệu. VNEdit gửi PNG đã gộp các lớp, nội dung yêu cầu và thông số mô hình bằng HTTPS, không lưu khóa vào nháp. Ảnh xem trước tối đa 1.536 px, hoặc 1.024 px trước khi thêm vùng trong suốt để mở rộng.
- Phản hồi cần có `data[0].b64_json`. VNEdit mở kết quả dưới dạng bản nháp mới. Giới hạn phản hồi là 32 MiB và kích thước ảnh tối đa 4.096 px mỗi chiều. Kết quả phụ thuộc dịch vụ, không có cam kết giữ chính xác hình dạng hoặc danh tính.
- **Gửi màu** chỉ chia sẻ thông số màu và hiệu ứng. **Gửi nháp ZIP** kèm ảnh gốc có thể còn tọa độ chụp và các lớp đang dùng. Người nhận vào biểu tượng thư mục trên trang chủ, chọn **Mở bản nháp ZIP được chia sẻ**. Giới hạn nhập 128 MiB. Mỗi bên chỉnh một bản sao riêng.
- **Xuất bản sao dữ liệu** tạo ZIP tổng hợp để lưu trữ, khác với ZIP của một nháp. **Xóa tất cả nháp và công thức** yêu cầu xác nhận và chỉ xóa dữ liệu cục bộ. Ảnh đã xuất, bản sao đã chia sẻ và dữ liệu bên cung cấp AI không bị xóa bởi thao tác này.

## Kiểm tra

Chạy các lệnh trong [README](../README.md) với Flutter 3.50.4. Để tạo lại ảnh chụp giao diện, dùng `flutter test test/beauty_flow_test.dart --dart-define=VNEDIT_SCREENS=true`. Bài kiểm thử dùng ảnh mẫu và bộ nhận diện mô phỏng. Trước khi phát hành, kiểm tra camera trước và sau, quyền thư viện, góc xoay, ảnh nhiều người, âm thanh MP4, xuất video ngắn, chia sẻ tệp, điều kiện mất mạng và giới hạn bộ nhớ trên thiết bị thật.
