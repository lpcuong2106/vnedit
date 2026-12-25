# Vnedit • Kế hoạch nâng cấp trình chỉnh ảnh tĩnh

Phạm vi gồm Android và iOS, sử dụng ảnh đơn, ảnh ghép và xử lý hàng loạt. Loại trừ video và Live Photo. Mốc kiểm kê là `065ed69` (0.2.0+2). Bảng ghi những việc cần làm từ mốc đó. Mỗi hàng mô tả một quy trình sử dụng, có thể bao gồm nhiều nút.

## Kết quả triển khai 0.3.0+3

**Có** nghĩa là thao tác đã được nối với bộ xử lý trong mã nguồn. **Một phần** ghi rõ phần đã chạy được và khoảng trống. **Chờ thử máy** áp dụng cho các plugin cần Android hoặc iOS thật. Các trạng thái này đánh giá quy trình của Vnedit. Mức độ giống từng phiên bản 醒图 còn cần đối chiếu trực tiếp.

[Ảnh chụp sáu màn hình](images/studio.jpg) · [Cách dùng](../README.md) · [Kiểm thử trên điện thoại](device-qa.md)

| Ưu tiên | Nhóm | Tình trạng và cách kiểm tra | Mã chính |
|---|---|---|---|
| P0 | Bóp mặt | **Có, chờ thử máy** · Chọn mặt, chỉnh thon, thu nhỏ, cằm, trán, mắt, mũi, nụ cười, môi. Có cọ đẩy và bóp độc lập. | [Chân dung](../lib/portrait.dart) |
| P0 | Da và khuyết điểm | **Có** · Làm mịn có giữ cạnh, nâng sáng, giảm quầng mắt, tô xóa mụn bằng tay. Chưa dò mụn tự động. | [Engine](../packages/engine/src/engine.cpp) |
| P0 | Trang điểm | **Một phần** · Son, má, chân mày, kẻ mắt, phấn mắt, tạo khối, sáng mắt và trắng răng. Dùng đường viền môi khi có. Tóc chỉ đổi màu bằng cọ. | [20 lựa chọn chân dung](../lib/portrait.dart) |
| P0 | Dáng | **Một phần** · Đẩy, bóp, nở, thu gọn, kéo dài bằng tay. Chưa có nhận diện khớp người hay khóa nền chống méo. | [Cọ](../lib/studio_controls.dart) |
| P0 | Xóa vật thể | **Một phần** · Tô hoặc khoanh vùng rồi nội suy từ biên theo hai trục. Chép vùng để sửa kết cấu. Chưa tái tạo nội dung khó bằng AI. | [Xử lý vùng](../packages/engine/src/engine.cpp) |
| P0 | Tách nền | **Có, chờ thử máy** · ML Kit chọn người. Có thể tự khoanh hoặc tô để xóa và giữ lại vùng bất kỳ. Nền mờ, 8 màu, nền ảnh và PNG trong suốt. | [Dựng ảnh](../lib/render.dart) |
| P0 | Nháp và hoàn tác | **Có** · Đọc JSON cũ, lưu lớp, tọa độ, nét và cài đặt mới, 100 trạng thái trong phiên, nhấn giữ so sánh. | [Dự án](../lib/projects.dart) |
| P1 | Ánh sáng, màu và chi tiết | **Có** · Tự chỉnh, phơi sáng, vùng sáng và tối, sắc độ, độ rực, nét, độ trong, giảm nhiễu, HSL 8 dải, đường cong sáng 3 điểm. | [Đường cong](../lib/curve.dart), [FFI](../packages/engine/lib/retouch.dart) |
| P1 | Cắt và xoay | **Có** · 8 tỷ lệ ngoài ảnh gốc, kéo khung, phóng ảnh, căn thẳng ±45°, xoay 90°, lật. | [Hình học](../lib/edit.dart) |
| P1 | Lọc và hiệu ứng | **Có** · Giữ 30 bộ lọc cũ. Bổ sung hạt phim, phai màu, tối góc, làm mờ và viền. | [Công cụ](../lib/studio_controls.dart) |
| P1 | Chữ, nhãn, vẽ | **Có** · Đổi nội dung, nét viền chữ, 16 nhãn biểu tượng, cọ vẽ và tô màu. | [Lớp nội dung](../lib/composition.dart) |
| P1 | Che chi tiết | **Có** · Khảm ô hoặc làm mờ bằng cọ và khoanh vùng. Nên che bằng màu đặc khi cần giữ kín thông tin. | [Vùng chọn](../lib/operations.dart) |
| P1 | Lớp và ghép ảnh | **Có** · Chồng ảnh, đưa lên trên, nhân đôi, hòa trộn, kéo, xoay. Ghép 2–9 ảnh, 4 bố cục, 6 tỷ lệ. Bố cục gộp thành một ảnh khi tiếp tục. | [Ghép](../lib/collage.dart) |
| P1 | Mẫu | **Một phần** · Lưu, dùng lại, xóa công thức màu cục bộ. Chưa nhập hoặc chia sẻ mẫu đầy đủ kèm lớp. | [Công thức](../lib/studio_io.dart) |
| P1 | Xuất và chia sẻ | **Có, chờ thử máy** · PNG, JPEG 50–100%, giới hạn 1.080, 2.048 hoặc 4.096 px. Áp màu hàng loạt, lưu bản sao, chia sẻ từng ảnh qua hệ thống. | [Xuất](../lib/studio_io.dart) |
| P1 | Máy ảnh | **Một phần, chờ thử máy** · Lọc trực tiếp, hẹn giờ 3 hoặc 10 giây, lưới, đèn, đổi camera và mở máy ảnh hệ thống. Chỉnh khuôn mặt sau khi chụp. | [Chụp ảnh](../lib/capture.dart) |
| P2 | Tạo sinh và dịch vụ trực tuyến | **Chưa có** · Tạo ảnh từ mô tả, thay hay mở rộng cảnh bằng AI, ảnh chân dung tạo sinh, kho cộng đồng và đồng bộ đa thiết bị. | Cần chọn mô hình và hạ tầng |

### Kết quả kiểm tra trong môi trường phát triển

- Flutter 3.50.4 trên Linux, `flutter pub get --enforce-lockfile` thành công, `flutter analyze --no-pub` không có cảnh báo. Cả 32 kiểm thử trong `flutter test --no-pub` đều qua. Bản đóng gói thử `flutter build bundle --debug --no-pub --target-platform linux-x64` chứa thư viện với hai hàm `vn_auto` và `vn_process`.
- [Điểm ảnh và hình học](../test/studio_test.dart) kiểm tra 20 lựa chọn chân dung với dữ liệu mô phỏng, cọ, khoanh vùng, đường viền môi, JPEG, PNG, tách nền, thứ tự thao tác, vùng cắt và ghép. [Kiểm thử giao diện](../test/studio_flow_test.dart) mở 12 nhóm công cụ ở 6 kích thước. [Mô phỏng nhận diện](../test/portrait_detection_test.dart) kiểm tra ảnh nhóm khi chỉ có đường viền của một mặt và khi mô hình đường viền không hoạt động.
- Chưa có APK hay bản cài iOS. Lệnh tạo APK dừng vì thiếu Android SDK. Xcode cần máy macOS. Chất lượng mô hình thực tế, bộ nhớ và plugin hệ thống chưa được xác nhận trên điện thoại.

### Các bước tiếp theo

1. **P0 trước phát hành** · Chạy [QA trên điện thoại](device-qa.md), đối chiếu bản cài Trung Quốc theo phiên bản và gói VIP. So sánh cùng bộ ảnh ở mức phóng 100%, đặc biệt tóc, mắt, răng, nền có chữ và ảnh nhóm. Khắc phục lỗi lộ nền, nhầm mặt hoặc mất dữ liệu trước khi phát hành.
2. **P1 chất lượng ảnh** · Đánh giá mô hình phân vùng tóc và cơ thể, lấp kết cấu cho nền phức tạp, khóa vùng khi chỉnh dáng, chỉnh từng ô ảnh ghép sau khi lưu. Thử xuất theo ô để vượt giới hạn 4.096 px, cân nhắc RAW, PSD, quản lý màu và tùy chọn siêu dữ liệu.
3. **P2 dịch vụ** · So sánh giải pháp tạo sinh chạy tại máy và máy chủ về giấy phép, chất lượng, bộ nhớ và chi phí. Nếu cần tải ảnh lên, thiết kế bước xin phép theo thao tác và chính sách xóa ảnh trước khi kích hoạt. Tách riêng đồng bộ, tài khoản, thư viện mẫu và kiểm duyệt nội dung.

## Đối chiếu trước khi viết mã

| Nhóm | Khả năng ở 0.2 | Mục tiêu kiểm tra | Căn cứ |
|---|---|---|---|
| Bóp mặt 瘦脸, 面部重塑 | Thiếu | Thu mặt, cằm, mắt, mũi, chọn từng mặt và dùng bút đẩy thủ công | [A], [C], [D] |
| Da 磨皮, 祛痘 | Thiếu | Làm mịn có giữ cạnh, sáng da, xóa mụn, giảm quầng thâm | [A], [D], [E] |
| Trang điểm 美妆 | Thiếu | Màu môi, má, làm trắng răng, tạo khối, chỉnh màu tóc | [A], [B], [D], [F] |
| Dáng 美体 | Thiếu | Thu, nở, đẩy theo vùng, kéo chân | [C], [D], [F] |
| Xóa vật thể 消除笔 | Thiếu | Tô lên vật, lấp nền, chép từ nguồn chọn tay khi nền khó | [C], [F], [G], [K] |
| Tách nền 抠图 | Một phần | Thêm ảnh nền, sửa viền vùng tách, làm mờ nền và thay màu nền ngoài 5 màu có sẵn | [B], [H], [I] |
| Ánh sáng 调节 | Một phần | Thêm phơi sáng, vùng sáng và tối, cân bằng màu và đường cong | [C], [E], [I] |
| Màu và chi tiết HSL | Một phần | Thêm chỉnh từng dải màu, độ nét, hạt phim, tối góc và chỉnh cục bộ | [E], [F], [I] |
| Cắt, xoay 构图 | Một phần | Dời khung, thu phóng thực, căn thẳng, tỷ lệ 3:4 | [C], [G], [I] |
| Bộ lọc 滤镜 | Có 30 màu, 6 bộ | Tái sử dụng công thức, phối với tinh chỉnh và hiệu ứng | [A], [B], [J] |
| Chữ, nhãn, vẽ 文字, 贴纸, 涂鸦 | Thiếu | Thêm, sửa, di chuyển, điều chỉnh kích thước và độ đậm | [D], [G], [L] |
| Che thông tin 马赛克 | Thiếu | Làm mờ hoặc chia ô theo nét vẽ | [G] |
| Lớp ảnh, ghép 拼图, 图层 | Thiếu | Thêm ảnh, sắp lớp, ghép nhiều ảnh, bố cục có sẵn | [D], [F], [I] |
| Mẫu 模板 | Thiếu | Lưu và áp dụng mẫu chỉnh màu cá nhân, bố cục ảnh | [B], [I] |
| Nhập, xuất, chia sẻ | Một phần | Xuất JPEG, chỉnh chất lượng và kích thước, áp dụng công thức cho nhiều tệp | [B], [C], [J] |
| Máy ảnh | Chỉ gọi camera hệ thống | So sánh chụp có làm đẹp, chọn hiệu ứng trước khi chụp | [H] |
| Nháp, so sánh, hoàn tác | Có | Giữ được bản nháp cũ, mỗi nét là một lần hoàn tác, hành vi xem trước và xuất thống nhất | [D], mã Vnedit |
| AI tạo sinh, dịch vụ trực tuyến | Thiếu | Tách riêng đánh giá ảnh chân dung AI, chỉnh bằng câu lệnh, chia sẻ mẫu và cộng đồng | [B], [H], [M] |

Ba phép thử bổ sung trên 0.2 xác nhận cả 5 bộ lọc chân dung đổi cả nền, lỗ trên mặt nạ chỉ trả về trong suốt hoặc màu nền, và cắt vuông ảnh ba dải màu chỉ giữ dải giữa. Căn cứ mã nguồn tại mốc kiểm kê gồm [các công cụ](https://github.com/lpcuong2106/vnedit/blob/065ed69/lib/editor.dart#L719-L865), [tham số nháp](https://github.com/lpcuong2106/vnedit/blob/065ed69/lib/edit.dart#L30-L92) và [bộ dựng ảnh](https://github.com/lpcuong2106/vnedit/blob/065ed69/lib/render.dart#L32-L112).

## Thứ tự triển khai

1. **Nền tảng** · Lưu thao tác theo tọa độ tương đối, đọc công thức cũ, tách phần xử lý nặng khỏi luồng giao diện. Dùng chung bộ xử lý khi xem và khi xuất. Thử với ảnh xoay, lật và đổi kích thước.
2. **Chân dung và sửa vùng** · Nhận diện khuôn mặt trên thiết bị, chọn mặt, thanh chỉnh và cọ. Vẽ vùng chọn trực tiếp, hoàn tác từng nét, thử xóa cả vùng sát mép. Không tự gửi ảnh lên mạng.
3. **Màu và bố cục** · Thêm các thanh điều chỉnh nâng cao, hiệu ứng, chọn vùng cắt và lớp nội dung. Giữ tông tối, phông Be Vietnam Pro, màu nhấn xanh, nút chạm lớn và nhãn Việt/Anh. Công cụ hay dùng có lối vào riêng từ trang chủ.
4. **Quy trình** · Kiểm tra xuất theo kích thước, định dạng và nhiều ảnh, đọc lại nháp, giới hạn bộ nhớ. Tránh áp vị trí khuôn mặt và nét cọ của ảnh cũ lên ảnh khác khi đồng bộ màu.
5. **Kiểm chứng** · Kiểm thử điểm ảnh, vòng đời dự án và luồng sử dụng Flutter. Đo trên iPhone và Android thật theo [danh sách QA](device-qa.md) trước phát hành. Với tính năng cần mô hình mới, đối chiếu giấy phép, chất lượng, bộ nhớ và quyền riêng tư trước khi phân phối.

## Nguồn và độ chắc chắn

Đúng ứng dụng 醒图 Trung Quốc, mã `com.xt.retouch`, [App Store CN 1500526240](https://apps.apple.com/cn/app/id1500526240). Mạng của máy phát triển trả HTTP 403 khi truy cập trực tiếp trang cửa hàng. Tư liệu lưu trữ xác nhận các nhóm chức năng đã từng xuất hiện. Hướng dẫn và nhận xét người dùng cho biết các thao tác cụ thể, có thể khác giữa bản, khu vực và gói VIP. Chưa xác minh từng nút của bản Android và iOS mới nhất. Các mục từ ứng dụng khác là gợi ý cho Vnedit, không dùng để quy kết tính năng cho 醒图.

- **A, B** · [Mô tả App Store CN lưu trữ][A] và [chính sách 醒图 năm 2022, mục 1.3–1.6][B].
- **C, D, E** · [Tổng hợp tính năng tiếng Trung][C], [ghi chép chỉnh mặt và ghép lớp][D], [bảng thông số chân dung, ánh sáng và HSL][E].
- **F, G, H** · [Nội dung bài hướng dẫn sử dụng][F], [xóa, che và chữ][G], [trải nghiệm tách ảnh và máy ảnh tháng 3/2026][H], [đổi nền bằng câu lệnh][N].
- **I, J, K, L** · [miniPaint][I], [ImageToolbox][J], [darktable Retouch][K], [PhotoEditor cho Android][L].
- **M** · [Ghi nhận bên thứ ba về ảnh chân dung AI][M]. Cần thử lại trên app thật.

[A]: https://github.com/Price-of-Privacy-in-Digital-Markets/app-rankings/blob/0d22498589d39fad4b838e4097e97fb79acda4e4/app_store/rankings/cn_TOP_FREE_IOS.json#L869-L884
[B]: https://github.com/EnlightenedAI/CAPP-130/blob/5aa710b142069e61a0ea6b5d15bdb9a4d8d5b48a/CAPP_130_Corpus/Original_policies/醒图.txt#L58-L84
[C]: https://github.com/Itucai/one3/blob/f904ceb25162de921abce2b113efe66edea73b41/ai-bot.cn/app/10626.html#L713-L724
[D]: https://github.com/ywsswy/ywsnote1/blob/1436e10460eb30856e7f743006a9f39080a31576/work/abbreviation/learn_to_die/p图/README.md#L9-L23
[E]: https://github.com/shuhaolin63-hash/photo_agent/blob/057accad79f41a210e234126f2d3ecabf423c48e/摄影_skills/skill_retouch/universal_param/xingtuparams.md
[F]: https://github.com/liuxingzhe/blog/blob/8b85246fc1b7ed0bd58b2fd729adc0e6e369372c/2025/05/13/fu-lao-shi-pai-she-jian-ji-xiu-tu-ai-quan-tao-ke-cheng/index.html#L490-L491
[G]: https://github.com/XxwlW/work_tools/blob/b16736b89eabd29448ceb60b2c3bce45a75243b5/xhs/内容/day11/出图指南.md#L159-L162
[H]: https://github.com/jianjun156/agent-j/blob/113ac47f1e9af2c16db9c8f889a5cf70335bc73e/data/ai-news/2026-03.json#L553-L559
[I]: https://github.com/viliusle/miniPaint#features
[J]: https://github.com/T8RIN/ImageToolbox#-features
[K]: https://github.com/darktable-org/dtdocs/blob/master/content/module-reference/processing-modules/retouch.md
[L]: https://github.com/burhanrashid52/PhotoEditor#features
[M]: https://github.com/maomao-1937/Personal-Projects/blob/ddf80b2b5c280568773b2145dbdd5d6b0bc8060a/ai-mirror-realm/docs/competitor-reverse-2026-10-12/FULL_CATALOG.md#L24-L28
[N]: https://github.com/jianjun156/agent-j/blob/113ac47f1e9af2c16db9c8f889a5cf70335bc73e/data/ai-news/2026-03.json#L285-L291
