# Phát hành VNEdit qua GitHub Actions và Codemagic

GitHub kiểm tra mỗi lần đẩy lên `main` và mỗi pull request. Khi bật phát hành, GitHub Actions gắn thẻ cho đúng commit trên `main` sau khi phân tích Flutter, chạy kiểm thử và build Android thành công. Việc kiểm tra iOS chạy độc lập. Codemagic nhận sự kiện tạo thẻ, ký bản Android và gửi lên kênh **Internal testing**. Không có bước tự động đưa ứng dụng lên Production.

## Thiết lập một lần

1. **Google Play.** Mở ứng dụng VNEdit hiện có. Kiểm tra tên gói `vn.vnedit.vnedit`, cấu hình Play App Signing và hoàn tất lần tải AAB đầu tiên trong Console nếu chưa làm. Bản đầu tiên đã chuẩn bị có mã phiên bản 4. Khi ứng dụng vẫn ở trạng thái Draft, Google có thể chỉ chấp nhận bản nháp. Hoàn tất thiết lập và bản thử nghiệm đầu tiên trước khi bật gửi tự động.
2. **Quyền truy cập Play.** Bật Google Play Android Developer API trong dự án Google Cloud. Tạo tài khoản dịch vụ và mời email của tài khoản đó trong Play Console → Users and permissions. Chỉ cấp quyền xem thông tin ứng dụng và phát hành lên các kênh thử nghiệm của VNEdit. Lưu khóa JSON riêng tư.
3. **[Codemagic](https://codemagic.io/apps).** Kết nối GitHub, chọn `lpcuong2106/vnedit` và dùng `codemagic.yaml` ở thư mục gốc. Kiểm tra mục Webhooks để bảo đảm Codemagic nhận sự kiện đẩy thẻ của kho mã này. Giữ quyền tạo thẻ `vnedit-internal-*` cho tài khoản và quy trình tin cậy. Không cho phép nhánh hoặc pull request không tin cậy sử dụng thông tin ký.
4. **Khóa ký.** Trong Team settings → codemagic.yaml settings → Code signing identities → Android keystores, tải kho khóa của VNEdit với tên tham chiếu `vnedit_upload`, bí danh `upload` và mật khẩu tương ứng. Kiểm tra chứng thư của khóa tải lên ở Play Console. Chứng thư ký ứng dụng do Google quản lý có thể khác. Nếu được Google chấp thuận đổi khóa tải lên, cập nhật dấu vân tay công khai ở `tool/play_release.sh` cùng lúc.
5. **Thông tin xác thực.** Trong Codemagic, tạo nhóm biến `vnedit_google_play` và đặt biến **Secure** `GOOGLE_PLAY_SERVICE_ACCOUNT_CREDENTIALS` bằng toàn bộ nội dung JSON của tài khoản dịch vụ. Giới hạn quyền sử dụng nhóm cho ứng dụng VNEdit. Không đưa JSON, mật khẩu hoặc khóa riêng vào GitHub hay nhật ký.
6. **Bật phát hành.** Vào [GitHub → Settings → Secrets and variables → Actions → Variables](https://github.com/lpcuong2106/vnedit/settings/variables/actions), tạo biến kho mã `VNEDIT_DEPLOY_INTERNAL` bằng `true`. Xóa hoặc đặt thành `false` để ngừng tạo thẻ phát hành mới. Tắt biến không hủy bản đang chạy trên Codemagic.

## Chạy và kiểm tra

- Để thử ngay trên commit hiện tại, chọn [Mobile checks → Run workflow](https://github.com/lpcuong2106/vnedit/actions/workflows/mobile.yml) trên `main`. Các lần đẩy sau đó tự kích hoạt quy trình. Nếu kiểm tra thất bại hoặc commit không còn đứng đầu `main`, hệ thống sẽ bỏ qua lần phát hành đó.
- Thẻ có dạng `vnedit-internal-<run_id>-<run_attempt>`. Mỗi lần chạy lại có thể tạo một bản phát hành mới. Không tạo thủ công các thẻ này. Chỉ quy trình gắn thẻ có quyền ghi vào GitHub.
- Codemagic lấy số sau dấu `+` trong `pubspec.yaml` cộng với `PROJECT_BUILD_NUMBER`. Với `0.4.0+4` và lần chạy số 1, mã Android là 5. Không giảm số cơ sở. Nếu đã gửi bản có số cao hơn bằng công cụ khác hoặc chuyển sang dự án Codemagic mới, tăng số cơ sở tới ít nhất mã cao nhất từng sử dụng.
- GitHub báo thành công khi đã đẩy thẻ. Xem tiến trình ký và tải lên trong Codemagic, rồi kiểm tra mã phiên bản trong Play Console → Internal testing. Khi Google yêu cầu bản nháp, chỉ dùng `submit_as_draft: true` nếu muốn lưu nháp và tự phát hành trong Console.
- Nếu không thấy bản dựng, kiểm tra webhook và thẻ trước khi thử lại. Nếu Google từ chối, kiểm tra quyền tài khoản dịch vụ, khóa tải lên, tên gói và mã phiên bản. Các mục thông tin cửa hàng, chính sách quyền riêng tư, an toàn dữ liệu và điều kiện xét duyệt được quản lý riêng trong Play Console.

[Ký Android](https://docs.codemagic.io/yaml-code-signing/signing-android/) · [Kích hoạt bằng thẻ](https://docs.codemagic.io/yaml-running-builds/starting-builds-automatically/) · [Phát hành Google Play](https://docs.codemagic.io/yaml-publishing/google-play/)
