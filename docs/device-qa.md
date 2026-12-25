# Kiểm thử trước phát hành

Đây là các ca cần kiểm tra trên điện thoại thật. Chưa dùng kết quả test máy tính để kết luận hiệu năng trên điện thoại.

| Luồng | Kết quả cần kiểm tra |
| --- | --- |
| Chọn ảnh, camera | Hủy không tạo nháp, ảnh EXIF dọc và ngang đúng hướng, khôi phục sau khi Android hủy activity |
| Ảnh nhóm và tóc rối | Tách nền ở chế độ máy bay, đổi màu, hoàn tác, xoay và mở lại nháp. So sánh viền tóc và nền PNG trong suốt |
| Thanh chỉnh màu | Đổi cường độ lọc, undo một lần cho mỗi lần kéo. Giữ so sánh rồi thả, xem lại thông số |
| Lưu | JPEG 12 MP chuyển thành PNG đúng kích thước trong giới hạn, không sửa ảnh gốc. Thử hết dung lượng và quyền bị từ chối |
| Nháp | Đóng ứng dụng, mở lại, xóa nháp, xác nhận ảnh thư viện vẫn còn |
| Truy cập | Kiểm tra tiếng Việt và Anh, màn hình hẹp, cỡ chữ lớn, xoay ngang |
| Riêng tư | Kiểm tra quyền và luồng mạng của SDK, xóa tệp tạm, khai báo dữ liệu trên store |

## Đo hiệu năng

Ghi model, hệ điều hành, RAM, phiên bản, tình trạng nhiệt và loại ảnh. Đo 30 lần mỗi kịch bản bằng bản profile hoặc release, tách lượt đầu và lượt có cache. Theo dõi RAM đỉnh và nhiệt sau 15 phút. Mục tiêu thử nghiệm trên máy tầm trung gồm mở JPEG 12 MP p95 ≤ 1,5 giây, kéo màu ở 60 fps và phân vùng người sau khi nạp model p95 ≤ 2 giây. Kiểm tra cấp phát khi mở ảnh 48 MP và khả năng hạ kích thước preview.

## Mốc sau

- Kiểm kê tính năng bản Trung Quốc trên Android và iOS theo phiên bản, tách nhóm chưa thể xác minh. Loại trừ video và Live Photo.
- Thử xuất ảnh chia ô, chỉnh vùng cắt, xử lý JPEG và lưu mặt nạ theo phiên bản model.
- Đo chất lượng làm đẹp, màu da và bảo vệ nền trước khi tích hợp trang điểm, tóc, chỉnh dáng.
- Camera trực tiếp, layer, chữ, ghép, mẫu và chia sẻ preset. Đánh giá phương án cộng đồng và quảng cáo riêng trước khi tích hợp SDK mạng.
