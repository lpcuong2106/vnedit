# VNEdit 0.4 · Đối chiếu 232 mục tham chiếu Meitu

Danh sách theo phạm vi nghiên cứu ban đầu. Các hàng có thể trùng công cụ hoặc mô tả một phần của cùng thao tác. Bảng phản ánh mã nguồn hiện tại, gồm cả phần kế thừa. Cần kiểm chứng thêm bằng Android và iOS thật, đặc biệt camera, phát hiện người, lưu thư viện và xuất video.

| Phân loại | Số mục | Ý nghĩa |
|---|---:|---|
| Trên máy | 158 | Đã có thao tác tương ứng trong ứng dụng |
| Một phần | 46 | Phạm vi hẹp hơn, mô phỏng hoặc cần nhiều bước |
| Cần API | 18 | Có luồng yêu cầu ảnh qua HTTPS. Cần dịch vụ tương thích và quyền sử dụng. Chưa xác nhận chất lượng đầu ra thực tế |
| Chưa có | 10 | Chưa tích hợp, hoặc thuộc dịch vụ riêng của Meitu |

Trong bảng, tính năng Video → Làm đẹp và công thức có hiệu ứng xử lý theo khung hình chỉ hỗ trợ tối đa 12 giây, cạnh dài tối đa 720 px, 12 fps. Các mẫu màu VNEdit do ứng dụng tự tính.

## Beauty

| STT | Nhóm | Tùy chọn tham chiếu | Mức hỗ trợ | Cách dùng hoặc giới hạn |
|---:|---|---|---|---|
| 1 | Mắt | Phóng to mắt | Trên máy | Khuôn mặt → Mắt |
| 2 | Mắt | Chỉnh riêng từng bên | Trên máy | Khuôn mặt → Mắt |
| 3 | Mắt | Nâng đuôi mắt | Trên máy | Khuôn mặt → Mắt |
| 4 | Mắt | Làm sáng mắt | Trên máy | Khuôn mặt → Mắt |
| 5 | Mắt | Giảm quầng thâm | Trên máy | Khuôn mặt → Mắt |
| 6 | Mắt | Giảm nếp nhăn | Trên máy | Khuôn mặt → Mắt |
| 7 | Mắt | Eye Retouch | Một phần | Khuôn mặt → Mắt · Gói Mắt tươi kết hợp bốn thao tác |
| 8 | Mắt | Phấn mắt | Trên máy | Khuôn mặt → Mắt |
| 9 | Mắt | Kẻ mắt | Trên máy | Khuôn mặt → Mắt |
| 10 | Mắt | Lông mi | Trên máy | Khuôn mặt → Mắt |
| 11 | Mắt | Mascara | Trên máy | Khuôn mặt → Mắt |
| 12 | Mắt | Bọng mắt cười | Trên máy | Khuôn mặt → Mắt |
| 13 | Mắt | Mẫu và độ đậm | Một phần | Khuôn mặt → Mắt và Chỉnh nhanh → Mắt tươi · Mẫu phối sẵn và cường độ, chưa có kho mẫu tải thêm |
| 14 | Chỉnh nhanh | Mức làm đẹp | Trên máy | Khuôn mặt → Chỉnh nhanh |
| 15 | Chỉnh nhanh | Da và môi | Trên máy | Khuôn mặt → Chỉnh nhanh |
| 16 | Chỉnh nhanh | Răng và cơ bắp | Một phần | Khuôn mặt → Môi & răng và Vóc dáng → Cơ bắp · Hai công cụ riêng |
| 17 | Chỉnh nhanh | Thông số đã dùng | Một phần | Nháp và hoàn tác · Lưu theo từng nháp |
| 18 | Da | Làm mịn (Smooth) | Trên máy | Khuôn mặt → Da |
| 19 | Da | Độ mịn | Trên máy | Khuôn mặt → Da |
| 20 | Da | Săn chắc (Firm) | Trên máy | Khuôn mặt → Da |
| 21 | Da | Kết cấu (Texture) | Trên máy | Khuôn mặt → Da |
| 22 | Da | Giảm bóng dầu | Trên máy | Khuôn mặt → Da |
| 23 | Da | Màu da (Skin Tone) | Trên máy | Khuôn mặt → Da |
| 24 | Da | Làm trắng | Trên máy | Khuôn mặt → Da |
| 25 | Da | Fair | Trên máy | Khuôn mặt → Da |
| 26 | Da | Pearl | Trên máy | Khuôn mặt → Da |
| 27 | Da | Xóa mụn và vết nhỏ | Trên máy | Cọ sửa → Xóa vật thể |
| 28 | Da | Chấm thủ công | Trên máy | Cọ sửa → Xóa vật thể |
| 29 | Da | Kích thước cọ | Trên máy | Cọ sửa → Xóa vật thể |
| 30 | Da | Nốt ruồi hoặc sẹo | Trên máy | Cọ sửa → Xóa vật thể |
| 31 | Da | Xử lý tự động | Cần API | Studio AI → Da sạch |
| 32 | Da | Xử lý thủ công | Trên máy | Cọ sửa → Xóa vật thể, Làm sáng hoặc Mịn da |
| 33 | Da | Nếp trán | Trên máy | Khuôn mặt → Da |
| 34 | Da | Rãnh cười | Trên máy | Khuôn mặt → Da |
| 35 | Khuôn mặt | Chỉnh đường nét | Trên máy | Khuôn mặt → Dáng mặt |
| 36 | Khuôn mặt | Thu gọn mặt | Trên máy | Khuôn mặt → Dáng mặt |
| 37 | Khuôn mặt | Thu nhỏ đầu | Trên máy | Khuôn mặt → Dáng mặt |
| 38 | Khuôn mặt | Làm đầy khuôn mặt | Trên máy | Khuôn mặt → Dáng mặt |
| 39 | Khuôn mặt | Góc hàm | Trên máy | Khuôn mặt → Dáng mặt |
| 40 | Khuôn mặt | Độ dài cằm | Trên máy | Khuôn mặt → Dáng mặt |
| 41 | Khuôn mặt | Độ nhô cằm | Một phần | Khuôn mặt → Dáng mặt · Biến dạng và ánh sáng 2D |
| 42 | Chân mày | Dáng chân mày | Trên máy | Khuôn mặt → Chân mày |
| 43 | Chân mày | Mẫu lông mày | Trên máy | Khuôn mặt → Chân mày |
| 44 | Chân mày | Độ đậm | Trên máy | Khuôn mặt → Chân mày |
| 45 | Chân mày | Màu mày | Trên máy | Khuôn mặt → Chân mày |
| 46 | Mũi | Độ rộng cánh mũi | Trên máy | Khuôn mặt → Mũi |
| 47 | Mũi | Độ cao sống mũi | Trên máy | Khuôn mặt → Mũi |
| 48 | Mũi | Nâng mũi | Trên máy | Khuôn mặt → Mũi |
| 49 | Mũi | Góc nghiêng | Cần API | Studio AI → Góc nghiêng |
| 50 | Miệng và răng | Độ đầy môi | Trên máy | Khuôn mặt → Môi & răng |
| 51 | Miệng và răng | Dáng miệng | Trên máy | Khuôn mặt → Môi & răng |
| 52 | Miệng và răng | Màu son | Trên máy | Khuôn mặt → Môi & răng |
| 53 | Miệng và răng | Độ đậm son | Trên máy | Khuôn mặt → Môi & răng |
| 54 | Miệng và răng | Mẫu son | Trên máy | Khuôn mặt → Môi & răng |
| 55 | Miệng và răng | Làm trắng | Trên máy | Khuôn mặt → Môi & răng |
| 56 | Miệng và răng | Chỉnh đều (Teeth Correction) | Cần API | Studio AI → Chỉnh đều răng |
| 57 | Trang điểm | Mẫu trang điểm | Trên máy | Khuôn mặt → Chỉnh nhanh |
| 58 | Trang điểm | Tông kem nền | Trên máy | Khuôn mặt → Trang điểm |
| 59 | Trang điểm | Độ phủ | Trên máy | Khuôn mặt → Trang điểm |
| 60 | Trang điểm | Màu má | Trên máy | Khuôn mặt → Trang điểm |
| 61 | Trang điểm | Độ đậm má | Trên máy | Khuôn mặt → Trang điểm |
| 62 | Trang điểm | Khối sáng và tối | Trên máy | Khuôn mặt → Trang điểm |
| 63 | Trang điểm | Cọ tạo khối | Trên máy | Cọ sửa → Tạo khối hoặc Làm sáng |
| 64 | Tóc | Thử kiểu tóc bằng AI | Cần API | Studio AI → Kiểu tóc |
| 65 | Tóc | Tóc mái (Bangs) | Một phần | Khuôn mặt → Tóc · Mô phỏng theo khung mặt hoặc dùng Studio AI |
| 66 | Tóc | Đổi màu tổng thể | Một phần | Khuôn mặt → Tóc · Nhuộm vùng ước lượng, có cọ sửa tay |
| 67 | Tóc | Gẩy sáng (Highlights) | Một phần | Khuôn mặt → Tóc · Vệt màu theo khung mặt |
| 68 | Tóc | Che chân tóc (Offset) | Một phần | Khuôn mặt → Tóc · Tô vùng chân tóc ước lượng |
| 69 | Tóc | Tăng lượng tóc | Một phần | Khuôn mặt → Tóc · Chỉnh hình khối |
| 70 | Tóc | Lấp vùng thưa | Cần API | Studio AI → Lấp tóc thưa |
| 71 | Tóc | Đường chân tóc | Một phần | Khuôn mặt → Tóc · Nhuộm viền ước lượng |
| 72 | Tóc | Độ phồng đỉnh đầu | Một phần | Khuôn mặt → Tóc · Kéo đỉnh đầu |
| 73 | Tóc | Vẽ thêm tóc (Grow) | Một phần | Cọ sửa → Nhuộm tóc hoặc Vẽ · Vẽ thủ công |
| 74 | Tóc | Kết cấu tóc | Một phần | Khuôn mặt → Tóc → Độ bóng · Tăng chi tiết vùng tóc |
| 75 | Tóc | Tóc ngắn thành dài | Cần API | Studio AI → Tóc dài hoặc Buộc hai bên |
| 76 | Tóc | Tóc buộc hai bên | Cần API | Studio AI → Tóc dài hoặc Buộc hai bên |
| 77 | Vóc dáng | Làm thon | Trên máy | Vóc dáng |
| 78 | Vóc dáng | Đường cong | Trên máy | Vóc dáng |
| 79 | Vóc dáng | Cơ bắp | Trên máy | Vóc dáng |
| 80 | Vóc dáng | Chiều cao | Trên máy | Vóc dáng |
| 81 | Vóc dáng | Khóa nền | Một phần | Vóc dáng · Giảm cong nền ngoài vùng người, còn phụ thuộc mặt nạ |
| 82 | Vóc dáng | Cổ | Trên máy | Vóc dáng |
| 83 | Vóc dáng | Vai | Trên máy | Vóc dáng |
| 84 | Vóc dáng | Cánh tay | Trên máy | Vóc dáng |
| 85 | Vóc dáng | Eo | Trên máy | Vóc dáng |
| 86 | Vóc dáng | Độ dài chân | Trên máy | Vóc dáng |
| 87 | Vóc dáng | Độ thon chân | Trên máy | Vóc dáng |
| 88 | Vóc dáng | Đẩy đường viền | Trên máy | Vóc dáng |
| 89 | Vóc dáng | Dáng đứng | Trên máy | Vóc dáng |

## Chỉnh ảnh

| STT | Nhóm | Tùy chọn tham chiếu | Mức hỗ trợ | Cách dùng hoặc giới hạn |
|---:|---|---|---|---|
| 90 | Bố cục | Tự do | Trên máy | Cắt ảnh |
| 91 | Bố cục | Hình vuông 1:1 | Trên máy | Cắt ảnh |
| 92 | Bố cục | Ảnh dọc 3:4 | Trên máy | Cắt ảnh |
| 93 | Bố cục | Ảnh ngang 4:3 | Trên máy | Cắt ảnh |
| 94 | Bố cục | Ảnh rộng 16:9 | Trên máy | Cắt ảnh |
| 95 | Bố cục | Xoay thủ công | Trên máy | Cắt ảnh |
| 96 | Bố cục | Cân thẳng tự động | Một phần | Cắt ảnh · Ước lượng theo cạnh nổi bật |
| 97 | Bố cục | Lật ngang | Trên máy | Cắt ảnh |
| 98 | Bố cục | Chỉnh ngang | Trên máy | Cắt ảnh |
| 99 | Bố cục | Chỉnh dọc | Trên máy | Cắt ảnh |
| 100 | Bố cục | Tự động | Một phần | Cắt ảnh · Ước lượng theo hướng các cạnh |
| 101 | Ánh sáng | Chỉnh tự động | Trên máy | Điều chỉnh |
| 102 | Ánh sáng | Sáng tối tổng thể | Trên máy | Điều chỉnh |
| 103 | Ánh sáng | Phơi sáng | Trên máy | Điều chỉnh |
| 104 | Ánh sáng | Vùng sáng | Trên máy | Điều chỉnh |
| 105 | Ánh sáng | Vùng tối | Trên máy | Điều chỉnh |
| 106 | Ánh sáng | Điểm trắng | Trên máy | Điều chỉnh |
| 107 | Ánh sáng | Điểm đen | Trên máy | Điều chỉnh |
| 108 | Ánh sáng | Độ tương phản | Trên máy | Điều chỉnh |
| 109 | Ánh sáng | Phai màu (Fade) | Trên máy | Hiệu ứng → Phai màu |
| 110 | Ánh sáng | Flash AI | Cần API | Studio AI → Flash AI |
| 111 | Ánh sáng | Cứu ảnh tối (Low-Light Fix) | Một phần | Studio AI → Cứu ảnh tối · Phơi sáng, vùng tối và giảm nhiễu |
| 112 | Ánh sáng | Ánh sáng 3D | Cần API | Studio AI → Ánh sáng 3D |
| 113 | Màu và nét | Nhiệt độ màu | Trên máy | Điều chỉnh |
| 114 | Màu và nét | Sắc độ (Tint) | Trên máy | Điều chỉnh |
| 115 | Màu và nét | Độ bão hòa | Trên máy | Điều chỉnh |
| 116 | Màu và nét | Hue | Trên máy | Màu HSL |
| 117 | Màu và nét | Saturation | Trên máy | Màu HSL |
| 118 | Màu và nét | Lightness | Trên máy | Màu HSL |
| 119 | Màu và nét | Màu vùng sáng | Một phần | Hiệu ứng → Màu vùng sáng hoặc vùng tối · Hòa trộn Screen |
| 120 | Màu và nét | Màu vùng tối | Một phần | Hiệu ứng → Màu vùng sáng hoặc vùng tối · Hòa trộn Multiply |
| 121 | Màu và nét | Curves | Trên máy | Đường cong |
| 122 | Màu và nét | Độ sắc nét | Trên máy | Điều chỉnh → Độ nét |
| 123 | Màu và nét | Khôi phục độ rõ | Trên máy | Studio AI → Phục hồi nét |
| 124 | Bộ lọc | Thư viện bộ lọc | Trên máy | Bộ lọc |
| 125 | Bộ lọc | Cường độ | Trên máy | Bộ lọc |
| 126 | Bộ lọc | Tông tự nhiên | Trên máy | Bộ lọc |
| 127 | Bộ lọc | Tông ấm và lạnh | Trên máy | Bộ lọc |
| 128 | Bộ lọc | Phim và hoài cổ | Trên máy | Bộ lọc |
| 129 | Bộ lọc | Tương phản mạnh | Trên máy | Bộ lọc |
| 130 | Bộ lọc | Milky | Một phần | Bộ lọc · Công thức màu riêng của VNEdit |
| 131 | Bộ lọc | Vandyke | Một phần | Bộ lọc · Công thức màu riêng của VNEdit |
| 132 | Hiệu ứng | Mờ hậu cảnh | Trên máy | Tách nền AI → Mờ nền |
| 133 | Hiệu ứng | Cường độ mờ | Trên máy | Tách nền AI → Mờ nền |
| 134 | Hiệu ứng | Tối hoặc sáng góc | Trên máy | Hiệu ứng |
| 135 | Hiệu ứng | Golden Hour | Trên máy | Hiệu ứng |
| 136 | Hiệu ứng | Lấp lánh | Trên máy | Hiệu ứng |
| 137 | Hiệu ứng | Lọt sáng | Trên máy | Hiệu ứng |
| 138 | Hiệu ứng | Bokeh | Trên máy | Hiệu ứng |
| 139 | Hiệu ứng | Cầu vồng | Trên máy | Hiệu ứng |

## AI và tách nền

| STT | Nhóm | Tùy chọn tham chiếu | Mức hỗ trợ | Cách dùng hoặc giới hạn |
|---:|---|---|---|---|
| 140 | Xóa và tách | Remover | Trên máy | Cọ sửa → Xóa vật thể hoặc Khoanh vùng |
| 141 | Xóa và tách | Cắt tự động | Trên máy | Tách nền AI → Sửa viền |
| 142 | Xóa và tách | Che vùng chọn | Trên máy | Tách nền AI → Sửa viền |
| 143 | Xóa và tách | Bảo vệ chân dung | Một phần | Tách nền AI → Sửa viền · Mặt nạ người và cọ giữ lại |
| 144 | Mở rộng ảnh | Giữ tỷ lệ | Cần API | Studio AI → Mở rộng |
| 145 | Mở rộng ảnh | Tự do | Cần API | Studio AI → Mở rộng |
| 146 | Mở rộng ảnh | Mức mở rộng | Cần API | Studio AI → Mở rộng |
| 147 | Tạo và phục hồi | Tranh minh họa | Cần API | Studio AI |
| 148 | Tạo và phục hồi | Nhân vật hoạt hình | Cần API | Studio AI |
| 149 | Tạo và phục hồi | Ảnh theo chủ đề | Cần API | Studio AI |
| 150 | Tạo và phục hồi | Yêu cầu bằng văn bản | Cần API | Studio AI |
| 151 | Tạo và phục hồi | Ảnh cũ | Cần API | Studio AI |
| 152 | Tạo và phục hồi | Ảnh thẻ | Một phần | Studio AI → Ảnh thẻ 3×4 · Cắt và nền trắng, chưa kiểm tra quy chuẩn giấy tờ |
| 153 | Tạo và phục hồi | Dự đoán gương mặt em bé | Cần API | Studio AI → Chân dung em bé · Chỉ tạo tranh minh họa |

## Trang trí

| STT | Nhóm | Tùy chọn tham chiếu | Mức hỗ trợ | Cách dùng hoặc giới hạn |
|---:|---|---|---|---|
| 154 | Chữ | Thêm chữ | Trên máy | Lớp ảnh → Thêm chữ |
| 155 | Chữ | Kiểu chữ | Trên máy | Lớp ảnh → Thêm chữ |
| 156 | Chữ | Màu chữ | Trên máy | Lớp ảnh → Thêm chữ |
| 157 | Chữ | Kích thước | Trên máy | Lớp ảnh → Thêm chữ |
| 158 | Chữ | Vị trí | Trên máy | Lớp ảnh → Thêm chữ |
| 159 | Chữ | Góc xoay | Trên máy | Lớp ảnh → Thêm chữ |
| 160 | Chữ | Độ trong suốt | Trên máy | Lớp ảnh → Thêm chữ |
| 161 | Chữ | Đổ bóng | Trên máy | Lớp ảnh → Thêm chữ |
| 162 | Chữ | Viền chữ | Trên máy | Lớp ảnh → Thêm chữ |
| 163 | Chữ | Màu nền chữ | Trên máy | Lớp ảnh → Thêm chữ |
| 164 | Nhãn và cọ | Thư viện | Trên máy | Lớp ảnh → Nhãn dán |
| 165 | Nhãn và cọ | Tự tạo | Một phần | Tách nền AI, xuất PNG, rồi Lớp ảnh → Thêm ảnh · Qua PNG |
| 166 | Nhãn và cọ | Hình và biểu tượng | Trên máy | Lớp ảnh → Nhãn dán |
| 167 | Nhãn và cọ | Bộ theo chủ đề | Trên máy | Lớp ảnh → Nhãn dán |
| 168 | Nhãn và cọ | Khung và viền ảnh | Trên máy | Viền |
| 169 | Nhãn và cọ | Magic Brush | Một phần | Cọ sửa → Truyện tranh, Vẽ hoặc Tô màu · Có cọ hiệu ứng cục bộ |

## Ghép ảnh

| STT | Nhóm | Tùy chọn tham chiếu | Mức hỗ trợ | Cách dùng hoặc giới hạn |
|---:|---|---|---|---|
| 170 | Bố cục | Nhiều ảnh | Trên máy | Ghép ảnh |
| 171 | Bố cục | Ảnh và video | Một phần | Video → Cắt ghép → Ảnh 3s · Ghép nối tiếp, chưa chia ô video |
| 172 | Bố cục | Chọn mẫu ghép | Trên máy | Ghép ảnh |
| 173 | Bố cục | Hai ảnh | Trên máy | Ghép ảnh |
| 174 | Bố cục | Ba ảnh | Trên máy | Ghép ảnh |
| 175 | Bố cục | Bốn ảnh trở lên | Trên máy | Ghép ảnh |
| 176 | Bố cục | Ghép thông minh | Trên máy | Ghép ảnh |
| 177 | Bố cục | Ghép liền mạch | Trên máy | Ghép ảnh |
| 178 | Tùy chỉnh | Khoảng cách | Trên máy | Ghép ảnh |
| 179 | Tùy chỉnh | Màu viền | Trên máy | Ghép ảnh |
| 180 | Tùy chỉnh | Bo góc | Trên máy | Ghép ảnh |
| 181 | Tùy chỉnh | Nền | Trên máy | Ghép ảnh |
| 182 | Tùy chỉnh | Chữ trên ảnh ghép | Trên máy | Ghép ảnh → Tiếp tục → Lớp ảnh |
| 183 | Tùy chỉnh | Lưu ảnh ghép HD | Một phần | Ghép ảnh → Tiếp tục → Lưu · Cạnh dài tối đa 3.072 px |

## Camera

| STT | Nhóm | Tùy chọn tham chiếu | Mức hỗ trợ | Cách dùng hoặc giới hạn |
|---:|---|---|---|---|
| 184 | Chụp và quay | Chụp ảnh | Trên máy | Chụp ảnh |
| 185 | Chụp và quay | Ghi video | Trên máy | Video → Quay video |
| 186 | Chụp và quay | Ảnh động (Live) | Một phần | Video → Quay clip 3 giây · MP4 ngắn, chưa có cặp ảnh và video Live Photo |
| 187 | Chụp và quay | Giả lập iPhone | Một phần | Chụp ảnh → Phone HDR · Màu mô phỏng riêng, không giả lập phần cứng |
| 188 | Chụp và quay | Bộ lọc trực tiếp | Trên máy | Chụp ảnh |
| 189 | Chụp và quay | Làm đẹp trực tiếp | Một phần | Chụp ảnh · Xem gần đúng, nhận diện lại khi chụp |
| 190 | Chụp và quay | Trang điểm trực tiếp | Một phần | Chụp ảnh · Xem gần đúng, nhận diện lại khi chụp |
| 191 | Chụp và quay | Nhãn dán động | Một phần | Chụp ảnh · Sao bám theo mặt, ảnh lưu là ảnh tĩnh |
| 192 | Chụp và quay | Nét vẽ tay | Trên máy | Chụp ảnh |
| 193 | Chụp và quay | Camera AR | Một phần | Chụp ảnh · Sao theo mặt |
| 194 | Chụp và quay | Động tác và chuyển cảnh | Một phần | Video → Cắt ghép → thêm video thứ hai · Có chuyển cảnh giữa clip, chưa nhận cử chỉ |

## Video

| STT | Nhóm | Tùy chọn tham chiếu | Mức hỗ trợ | Cách dùng hoặc giới hạn |
|---:|---|---|---|---|
| 195 | Biên tập | Chọn và biên tập clip | Trên máy | Video → Cắt ghép |
| 196 | Biên tập | Bộ lọc video | Trên máy | Video → Bộ lọc |
| 197 | Biên tập | Nâng chất lượng AI | Một phần | Video → Làm đẹp → Nét và sáng · Tăng độ nét, nâng vùng tối và lọc nhiễu cục bộ |
| 198 | Biên tập | Chữ và phông | Trên máy | Video → Chữ & nhãn |
| 199 | Biên tập | Nhãn dán | Trên máy | Video → Chữ & nhãn |
| 200 | Biên tập | Hiệu ứng động | Trên máy | Video → Hiệu ứng |
| 201 | Biên tập | Nhạc nền | Trên máy | Video → Âm thanh → Nhạc từ máy |
| 202 | Làm đẹp | Trang điểm | Trên máy | Video → Làm đẹp |
| 203 | Làm đẹp | Săn da | Trên máy | Video → Làm đẹp |
| 204 | Làm đẹp | Sáng da | Trên máy | Video → Làm đẹp |
| 205 | Làm đẹp | Che khuyết điểm | Một phần | Video → Làm đẹp · Mịn da và giảm quầng thâm |
| 206 | Làm đẹp | Giảm nếp nhăn | Trên máy | Video → Làm đẹp |
| 207 | Làm đẹp | Chỉnh vóc dáng | Trên máy | Video → Làm đẹp |

## Mẫu và lưu

| STT | Nhóm | Tùy chọn tham chiếu | Mức hỗ trợ | Cách dùng hoặc giới hạn |
|---:|---|---|---|---|
| 208 | Công thức | Áp công thức ảnh | Trên máy | Công thức → Màu đã lưu |
| 209 | Công thức | Áp công thức video | Trên máy | Video → Bộ lọc → Công thức |
| 210 | Công thức | Lưu và dùng lại | Trên máy | Công thức → Lưu màu |
| 211 | Công thức | Gợi ý theo ảnh | Một phần | Công thức → Gợi ý theo ảnh · Theo độ sáng và thiên màu |
| 212 | Công thức | Mẫu mới | Một phần | Công thức → Milky, Vandyke hoặc Amber · Mẫu có sẵn |
| 213 | Công thức | Đăng công thức | Một phần | Công thức → Gửi màu hoặc Nhận màu · Chia sẻ tệp, chưa đăng bảng tin |
| 214 | Lưu và chia sẻ | Ảnh trước và sau | Một phần | Nhấn giữ Ảnh gốc · So sánh tại chỗ |
| 215 | Lưu và chia sẻ | Thư viện máy | Trên máy | Lưu hoặc Xem & lưu |
| 216 | Lưu và chia sẻ | Ứng dụng khác | Trên máy | Lưu hoặc Xem & lưu |
| 217 | Lưu và chia sẻ | Cùng chỉnh ảnh | Một phần | Công thức → Gửi nháp ZIP và Dữ liệu trên máy → Mở bản nháp ZIP · Trao đổi bản sao, chưa đồng bộ thời gian thực |
| 218 | Lưu và chia sẻ | Quản lý bài đăng | Chưa có | Chưa có bảng tin và máy chủ bài đăng |

## Tài khoản

| STT | Nhóm | Tùy chọn tham chiếu | Mức hỗ trợ | Cách dùng hoặc giới hạn |
|---:|---|---|---|---|
| 219 | Gói thành viên | Công cụ chuyên sâu | Một phần | Công cụ và tài nguyên có sẵn trong bản cài · Có sẵn, chưa phân quyền theo gói |
| 220 | Gói thành viên | Kho nội dung | Một phần | Công cụ và tài nguyên có sẵn trong bản cài · Tài nguyên đi kèm ứng dụng |
| 221 | Gói thành viên | Nội dung đối tác | Chưa có | Cần nội dung và quyền sử dụng từ đối tác |
| 222 | Gói thành viên | Kỳ gia hạn | Chưa có | Chưa có sản phẩm đăng ký trong App Store hoặc Google Play |
| 223 | Gói thành viên | Quản lý gia hạn | Chưa có | Chưa có sản phẩm đăng ký trong App Store hoặc Google Play |
| 224 | Quyền riêng tư | Tài khoản liên kết | Chưa có | Ứng dụng chưa có dịch vụ tài khoản |
| 225 | Quyền riêng tư | Thông tin liên kết | Chưa có | Ứng dụng chưa có dịch vụ tài khoản |
| 226 | Quyền riêng tư | Mật khẩu | Chưa có | Ứng dụng chưa có dịch vụ tài khoản |
| 227 | Quyền riêng tư | Lịch sử đăng nhập | Chưa có | Ứng dụng chưa có dịch vụ tài khoản |
| 228 | Quyền riêng tư | Đề xuất nội dung | Một phần | Công thức → Gợi ý theo ảnh · Gợi ý cục bộ khi nhấn nút |
| 229 | Quyền riêng tư | Tài nguyên và quảng cáo | Chưa có | Ứng dụng không có quảng cáo hoặc hồ sơ quảng cáo |
| 230 | Quyền riêng tư | Xuất bản sao | Trên máy | Dữ liệu trên máy → Xuất bản sao dữ liệu |
| 231 | Quyền riêng tư | Xóa tài khoản ứng dụng | Một phần | Dữ liệu trên máy → Xóa tất cả nháp và công thức · Xóa dữ liệu cục bộ, chưa có tài khoản trực tuyến |
| 232 | Quyền riêng tư | Xóa tài khoản Meitu | Chưa có | Chỉ chủ tài khoản có thể thao tác trong Meitu |
