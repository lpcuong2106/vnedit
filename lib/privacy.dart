import 'package:material_ui/material_ui.dart';

import 'text.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  static const _sections = [
    (
      'Ảnh, video và quyền truy cập',
      'Photos, video and permissions',
      'Bạn có thể chỉnh sửa trên thiết bị mà không cần đăng ký tài khoản VNEdit. Ứng dụng đọc ảnh, video, âm thanh và tệp bạn chọn để chỉnh sửa, xem trước và xuất kết quả. Chức năng chụp ảnh cần quyền máy ảnh. Khi bạn quay video qua ứng dụng máy ảnh của hệ thống, ứng dụng đó có thể ghi âm theo quyền đã cấp. Bạn có thể đổi quyền trong phần cài đặt của thiết bị.',
      'Local editing does not require a VNEdit account. The app reads the photos, videos, audio and files you select for editing, preview and export. Photo capture uses camera permission. When you record a video in the system camera app, that app may record audio according to its permissions. You can change permissions in device settings.',
    ),
    (
      'Khuôn mặt và vóc dáng',
      'Faces and bodies',
      'Google ML Kit phân tích ảnh và khung hình trên thiết bị để tìm vùng mặt, điểm mốc, tư thế và đường viền người. VNEdit dùng kết quả để áp dụng hiệu ứng, không dùng để xác định danh tính. Bản nháp có thể chứa ảnh gốc và tọa độ chỉnh sửa. SDK của Google có thể gửi thông tin kỹ thuật về thiết bị, ứng dụng, mức sử dụng tính năng và lỗi đến Google để chẩn đoán và cải thiện dịch vụ.',
      'Google ML Kit processes images and frames on your device to locate faces, landmarks, poses and silhouettes. VNEdit uses these results to apply effects and does not identify people. Drafts may contain the original image and edit coordinates. Google SDKs may send technical device, app, feature usage and error information to Google for diagnostics and service improvement.',
    ),
    (
      'Tạo ảnh trực tuyến',
      'Online image generation',
      'Chỉ khi bạn xác nhận Gửi ảnh, VNEdit mới gửi bản xem trước PNG đã gộp các lớp, yêu cầu chỉnh sửa, thông số mô hình và khóa API nếu bạn đã nhập, qua HTTPS tới dịch vụ đã chọn. Ảnh có thể chứa khuôn mặt và thông tin riêng tư. Địa chỉ mặc định thuộc OpenAI. Bạn có thể chọn máy chủ khác hoặc bỏ qua tính năng này. Chỉ dùng máy chủ bạn tin cậy và ảnh bạn có quyền gửi. Khóa không được ghi vào bản nháp. Nhà cung cấp nhận địa chỉ IP và có thể tính phí, xử lý hoặc lưu dữ liệu theo chính sách riêng. Hãy liên hệ nhà cung cấp để hỏi về thời hạn lưu hoặc xóa dữ liệu đã gửi.',
      'Only when you confirm Send photo does VNEdit send a flattened PNG preview, your instructions, model settings and any API key you entered over HTTPS to the selected provider. Photos may contain faces and private information. The default endpoint belongs to OpenAI. You can select another server or skip this feature. Use a trusted server and only send images you have permission to share. API keys are not saved in drafts. The provider receives your IP address and may charge fees, process or retain data under its own policy. Contact the provider about retention or deletion of submitted data.',
    ),
    (
      'Lưu trữ và xóa dữ liệu',
      'Storage and deletion',
      'VNEdit lưu nháp ảnh và công thức trong vùng lưu trữ của ứng dụng cho đến khi bạn xóa. Tệp tạm có thể còn trong bộ nhớ đệm. Vào Dữ liệu trên máy để xuất bản sao hoặc xóa toàn bộ nháp và công thức. Xóa dữ liệu ứng dụng trong cài đặt thiết bị để xóa cả tùy chọn và bộ nhớ đệm. Ảnh và video đã xuất, các bản sao đã chia sẻ và dữ liệu ở dịch vụ trực tuyến được quản lý riêng.',
      'Photo drafts and recipes stay in app storage until deleted. Temporary files may remain in the cache. Open Local data to export a copy or delete all drafts and recipes. Clear the app’s storage in device settings to remove settings and cache too. Exported media, shared copies and data submitted to online services are managed separately.',
    ),
    (
      'Khi bạn chia sẻ',
      'Sharing',
      'Ứng dụng hoặc người nhận bạn chọn sẽ nhận tệp bạn chia sẻ. ZIP của bản nháp và bản sao dữ liệu có thể chứa ảnh gốc, thông tin vị trí có sẵn trong ảnh, chữ, lớp ảnh và thông số chỉnh sửa. Hãy kiểm tra nội dung trước khi gửi. Bạn có thể chỉ chia sẻ công thức màu để giữ ảnh trên máy.',
      'The app or recipient you choose receives the files you share. Draft ZIPs and backups may include original photos, embedded location metadata, text, image layers and edit settings. Review them before sending. Share only a color recipe to keep the image on your device.',
    ),
    (
      'Liên hệ về quyền riêng tư',
      'Privacy contact',
      'Nhà phát triển VNEdit là Lê Phú Cường. Gửi thắc mắc hoặc yêu cầu liên quan đến dữ liệu cho lpcuong2106@gmail.com. Vui lòng không gửi khóa API, mật khẩu hoặc ảnh riêng tư qua email.',
      'VNEdit is developed by Lê Phú Cường. Send questions or data requests to lpcuong2106@gmail.com. Please keep API keys, passwords and private images out of email.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return Scaffold(
      appBar: AppBar(title: Text(t('Quyền riêng tư', 'Privacy policy'))),
      body: SafeArea(
        child: SelectionArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('VNEdit 1.0.0', style: TextStyle(color: lime)),
                for (final (title, enTitle, body, enBody) in _sections) ...[
                  const SizedBox(height: 20),
                  Text(t(title, enTitle), style: heading),
                  const SizedBox(height: 8),
                  Text(
                    t(body, enBody),
                    style: const TextStyle(height: 1.55, fontSize: 16),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
