import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:http/http.dart' as http;

import 'render.dart';

enum Concept {
  custom('Yêu cầu riêng', 'Custom', ''),
  hair(
    'Kiểu tóc',
    'Hairstyle',
    'Try a flattering contemporary layered haircut.',
  ),
  bangs(
    'Mái bằng',
    'Bangs',
    'Add realistic bangs with individually detailed strands.',
  ),
  longHair(
    'Tóc dài',
    'Long hair',
    'Extend the hair to the shoulders, matching its original texture and color.',
  ),
  tails('Buộc hai bên', 'Pigtails', 'Style the hair in twin ponytails.'),
  hairFill(
    'Lấp tóc thưa',
    'Fill hair',
    'Fill sparse areas along the hairline with natural hair.',
  ),
  dress(
    'Trang phục',
    'Outfit',
    'Replace the outfit with an elegant tailored jacket.',
  ),
  smile(
    'Chỉnh đều răng',
    'Align teeth',
    'Gently align visible teeth while retaining the original smile.',
  ),
  profile(
    'Góc nghiêng',
    'Profile',
    'Refine the chin and nasal profile very subtly.',
  ),
  clear(
    'Da sạch',
    'Clear skin',
    'Remove temporary blemishes and soften scars, preserving skin texture.',
  ),
  erase(
    'Dọn nền',
    'Clean up',
    'Remove distracting objects and passersby from the background.',
  ),
  expand(
    'Mở rộng',
    'Expand',
    'Fill only the transparent margins by continuing the scene. Keep all existing pixels in their original position.',
  ),
  light(
    'Ánh sáng 3D',
    'Relight',
    'Relight the scene with soft three-point lighting and natural shadows.',
  ),
  flash(
    'Flash AI',
    'AI flash',
    'Simulate a soft on-camera flash, expose the subject and preserve the background.',
  ),
  restore(
    'Phục hồi ảnh cũ',
    'Restore',
    'Repair scratches, dust and fading in this photograph. Preserve the original details.',
  ),
  id(
    'Chân dung thẻ',
    'ID portrait',
    'Produce a formal head-and-shoulders portrait, centered against a plain white backdrop.',
  ),
  cartoon(
    'Hoạt hình',
    'Cartoon',
    'Draw a hand-painted original cartoon portrait with a simple pastel background.',
  ),
  illustration(
    'Minh họa',
    'Illustration',
    'Create an original watercolor travel illustration with ink linework.',
  ),
  theme(
    'Ảnh chủ đề',
    'Theme',
    'Reimagine the photo in a dreamy spring garden with soft cinematic lighting.',
  ),
  family(
    'Chân dung em bé',
    'Baby portrait',
    'Create a fictional fully clothed infant portrait inspired by the facial features in the image. This is an illustration, not a prediction.',
  );

  const Concept(this.vi, this.en, this.prompt);
  final String vi, en, prompt;
}

class ImageRequest {
  const ImageRequest({
    required this.endpoint,
    required this.token,
    required this.model,
    required this.prompt,
  });
  final Uri endpoint;
  final String token, model, prompt;
  bool get valid =>
      endpoint.scheme == 'https' &&
      endpoint.host.isNotEmpty &&
      endpoint.userInfo.isEmpty &&
      !endpoint.hasQuery &&
      !endpoint.hasFragment &&
      prompt.trim().isNotEmpty &&
      model.trim().isNotEmpty &&
      !token.contains(RegExp(r'[\r\n]'));

  // Only the flattened, re-encoded preview and the visible prompt leave the
  // device. Never forward a token through a redirect or fetch a returned URL.
  Future<Uint8List> submit(http.Client client, Uint8List input) async {
    if (!valid) throw const FormatException();
    final request = http.MultipartRequest('POST', endpoint)
      ..followRedirects = false
      ..fields.addAll({
        'model': model,
        'prompt': prompt,
        'size': 'auto',
        'n': '1',
      })
      ..files.add(
        http.MultipartFile.fromBytes(
          'image',
          input,
          filename: 'preview.png',
          contentType: http.MediaType('image', 'png'),
        ),
      );
    if (token.isNotEmpty) request.headers['Authorization'] = 'Bearer $token';
    final response = await client
        .send(request)
        .timeout(const Duration(minutes: 3));
    if (response.statusCode != 200) {
      throw ImageResponseError(response.statusCode);
    }
    final body = BytesBuilder(copy: false);
    await for (final chunk in response.stream.timeout(
      const Duration(seconds: 45),
    )) {
      if (body.length + chunk.length > 32 * 1024 * 1024) {
        throw const FormatException();
      }
      body.add(chunk);
    }
    final payload = jsonDecode(utf8.decode(body.takeBytes()));
    final bytes = base64Decode(payload['data'][0]['b64_json'] as String);
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final desc = await ui.ImageDescriptor.encoded(buffer);
      try {
        if (desc.width > 4096 || desc.height > 4096) {
          throw const FormatException();
        }
      } finally {
        desc.dispose();
      }
    } finally {
      buffer.dispose();
    }
    return bytes;
  }
}

class ImageResponseError implements Exception {
  const ImageResponseError(this.code);
  final int code;
}

Future<Uint8List> expandCanvas(
  Uint8List pngBytes,
  int horizontal,
  int vertical,
) async {
  final codec = await ui.instantiateImageCodec(pngBytes);
  try {
    final image = (await codec.getNextFrame()).image;
    try {
      final w = (image.width * horizontal / 100).round(),
          h = (image.height * vertical / 100).round();
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawImage(
        image,
        ui.Offset(
          (w - image.width) ~/ 2.0 * 1.0,
          (h - image.height) ~/ 2.0 * 1.0,
        ),
        ui.Paint(),
      );
      final picture = recorder.endRecording();
      try {
        final expanded = await picture.toImage(w, h);
        try {
          return await png(expanded);
        } finally {
          expanded.dispose();
        }
      } finally {
        picture.dispose();
      }
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}
