import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';
import 'package:path_provider/path_provider.dart';

import 'edit.dart';

Future<ui.Image> decodePhoto(File file, {int? limit}) async {
  final buffer = await ui.ImmutableBuffer.fromFilePath(file.path);

  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (w, h) {
      final scale = limit == null ? 1.0 : math.min(1.0, limit / math.max(w, h));
      return ui.TargetImageSize(
        width: math.max(1, (w * scale).round()),
        height: math.max(1, (h * scale).round()),
      );
    },
  );
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

class PhotoPainter extends CustomPainter {
  PhotoPainter(this.photo, this.edit, this.mask);
  final ui.Image photo;
  final Edit edit;
  final ui.Image? mask;

  @override
  void paint(Canvas canvas, Size size) {
    final output = edit.outputSize(photo.width, photo.height);
    final bounds = Offset.zero & size;
    canvas.save();
    canvas.clipRect(bounds);
    final cutout = edit.background != Backdrop.original && mask != null;
    if (cutout) {
      canvas.drawColor(edit.background.color, BlendMode.srcOver);
      canvas.saveLayer(bounds, Paint());
    }
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / output.width, size.height / output.height);
    if (edit.mirror) canvas.scale(-1, 1);
    canvas.rotate(edit.turns * math.pi / 2);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: photo.width.toDouble(),
      height: photo.height.toDouble(),
    );
    canvas.drawImage(
      photo,
      rect.topLeft,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = ColorFilter.matrix(edit.matrix),
    );
    if (cutout) {
      final m = mask!;
      canvas.drawImageRect(
        m,
        Rect.fromLTWH(0, 0, m.width.toDouble(), m.height.toDouble()),
        rect,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..blendMode = BlendMode.dstIn,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PhotoPainter old) =>
      old.photo != photo || old.edit != edit || old.mask != mask;
}

Future<Uint8List> png(ui.Image image) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) throw StateError('PNG encoding failed');
  return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
}

Future<Uint8List> renderPng(ui.Image photo, Edit edit, ui.Image? mask) async {
  if (mask == null && edit.background != Backdrop.original) {
    throw StateError('Missing portrait mask');
  }
  final size = edit.outputSize(photo.width, photo.height);
  final recorder = ui.PictureRecorder();
  PhotoPainter(photo, edit, mask).paint(Canvas(recorder), size);
  final picture = recorder.endRecording();
  try {
    final result = await picture.toImage(
      size.width.toInt(),
      size.height.toInt(),
    );
    try {
      return await png(result);
    } finally {
      result.dispose();
    }
  } finally {
    picture.dispose();
  }
}

// Normalize EXIF orientation and bound channel traffic before native inference.
Future<ui.Image> portraitMask(File source) async {
  final directory = await (await getTemporaryDirectory()).createTemp('vnedit-');
  final detector = SelfieSegmenter(mode: SegmenterMode.single);
  try {
    final small = await decodePhoto(source, limit: 512);
    final input = File('${directory.path}/portrait.png');
    try {
      await input.writeAsBytes(await png(small));
    } finally {
      small.dispose();
    }
    final mask = await detector.processImage(
      InputImage.fromFilePath(input.path),
    );
    if (mask == null || mask.confidences.length != mask.width * mask.height) {
      throw StateError('Invalid mask');
    }
    final pixels = Uint8List(mask.width * mask.height * 4);
    for (int i = 0; i < mask.confidences.length; i++) {
      final t = ((mask.confidences[i] - 0.12) / 0.76).clamp(0.0, 1.0);
      pixels[i * 4 + 3] = (255 * t * t * (3 - 2 * t)).round();
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
    final descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: mask.width,
      height: mask.height,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    try {
      final codec = await descriptor.instantiateCodec();
      try {
        return (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } finally {
      descriptor.dispose();
      buffer.dispose();
    }
  } finally {
    await directory.delete(recursive: true);
    await detector.close();
  }
}
