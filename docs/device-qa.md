# Kiểm thử trước phát hành Vnedit 0.3

Các ca dưới đây **chưa chạy trên thiết bị thật**. Thử Android 10 trở lên và iOS 16 trở lên, tối thiểu một máy tầm trung và một máy có camera trước/sau. Ghi mẫu máy, hệ điều hành, bộ nhớ, mã bản dựng, ảnh đầu vào, bước thực hiện, ảnh kết quả và lỗi.

| Luồng | Thao tác và tiêu chí |
|---|---|
| Mở ảnh | Hủy bộ chọn không tạo nháp. Kiểm tra EXIF dọc/ngang. Mở lại sau khi Android hủy activity, bao gồm trường hợp chọn nhiều ảnh. |
| Máy ảnh | Thử từ chối rồi cấp quyền, chuyển ứng dụng khi đang đếm giờ, đổi camera liên tiếp, bật đèn khi máy không hỗ trợ, lưới, màu, máy ảnh hệ thống. Chỉ chụp ảnh tĩnh, không yêu cầu mic. |
| Ảnh nhóm | Thử 1, 2, 5 người, mặt nghiêng, da nhiều tông, kính, tóc che mắt và ảnh không có người ở chế độ máy bay. Chọn từng mặt, kiểm tra điểm đánh dấu và đúng người khi tô son, thu mặt, chỉnh mắt. So sánh đường viền trước và sau chỉnh. |
| Cọ | Thử đẩy nét, thu dáng cạnh đường thẳng, mịn da trên vùng có lông mày. Zoom, chuyển về chỉnh tiếp, cắt, lật, xoay rồi vẽ. Hoàn tác một lần cho mỗi nét. |
| Xóa vật thể | Dùng cọ và khoanh vùng để xóa chi tiết nhỏ, sát biên, nền gạch, bóng đổ. Thử lấy mẫu chép vùng. Kiểm tra đường nối và chi tiết ngoài vùng chọn khi xuất. |
| Tách nền | Thử tóc rối, viền áo và đồ vật. Phục hồi phần bị xóa, xóa tay, đổi nền ảnh và nền mờ, khôi phục nháp, xuất PNG trong suốt và JPEG nền trắng. |
| Tinh chỉnh | Kéo nhanh thanh HSL và từng điểm đường cong rồi đổi công cụ. Kết quả cuối phải khớp ảnh xuất. Giữ so sánh rồi thả. Kiểm tra undo và redo mỗi lần kéo. |
| Lớp và ghép | Ghép 2 và 9 ảnh, đổi vị trí, đổi tỷ lệ. Thử nhiều lớp ảnh, xoay, nhân đôi, đưa lên trên, đổi hòa trộn, chữ nhiều dòng có dấu và nhãn. Kiểm tra vị trí sau khi mở lại nháp. |
| Công thức | Lưu và dùng lại trên ảnh khác. Xuất nhiều ảnh hỗn hợp dọc/ngang, kiểm tra chỉ sao chép tông màu và hiệu ứng. Thử hủy, tệp hỏng, hết dung lượng và quyền bị từ chối. |
| Xuất và chia sẻ | Thử PNG và JPEG 50, 92, 100% ở cả ba kích cỡ. Kiểm tra ảnh gốc còn nguyên. Thử mở tệp ở ứng dụng nhận, hủy chia sẻ và bảng chia sẻ trên iPad. |
| Nháp | Kiểm tra nháp 0.2, thoát và mở lại 0.3, gỡ lớp, xóa nháp. Tệp gốc trong thư viện phải còn nguyên. |
| Giao diện | Kiểm tra tiếng Việt/Anh, phông chữ lớn, màn hình hẹp và ngang, TalkBack, VoiceOver, giảm chuyển động, vùng chạm và bàn phím. |
| Riêng tư | Kiểm tra quyền, lưu lượng mạng của SDK, tệp tạm khi hủy và khi gặp lỗi, cấu hình sao lưu và khai báo dữ liệu trên cửa hàng. |

## Đo hiệu năng

Đo 30 lần mỗi kịch bản bằng bản profile hoặc release, tách lượt đầu và lượt có cache. Theo dõi RAM đỉnh, số khung hình bị trễ và nhiệt sau 15 phút. Mục tiêu thử nghiệm trên máy tầm trung gồm mở JPEG 12 MP p95 ≤ 1,5 giây, kéo màu ở 60 fps và phân vùng người sau khi nạp mô hình p95 ≤ 2 giây. Chưa có số đo thực tế. Thử thêm ảnh 48 MP, chuỗi 100 nét, xuất 4.096 px có nhiều lớp và xuất hàng loạt.

## Đối chiếu trực tiếp với 醒图

Ghi nền tảng, phiên bản, gói miễn phí hoặc VIP, đường dẫn màn hình và ảnh minh họa được phép sử dụng. Đánh giá theo [từng nhóm thao tác](photo-editing-plan.md). Tách riêng trường hợp chưa kiểm chứng, chức năng có một phần và chức năng chưa có. Loại trừ video và Live Photo.
