import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';
import 'package:path_provider/path_provider.dart';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

import 'composition.dart';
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

/// Ownership of the result belongs to the caller, even for a neutral edit.
Future<ui.Image> processPhoto(ui.Image source, List<double> commands) async {
  if (commands.isEmpty) return source.clone();
  final raw = await source.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  if (raw == null) throw StateError('Cannot read pixels');
  final w = source.width, h = source.height;
  final result = await compute(_runPixels, (
    raw.buffer.asUint8List(raw.offsetInBytes, raw.lengthInBytes),
    w,
    h,
    commands,
  ));
  final buffer = await ui.ImmutableBuffer.fromUint8List(result);
  final desc = ui.ImageDescriptor.raw(
    buffer,
    width: w,
    height: h,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  try {
    final codec = await desc.instantiateCodec();
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  } finally {
    desc.dispose();
    buffer.dispose();
  }
}

Uint8List _runPixels((Uint8List, int, int, List<double>) job) {
  final (pixels, w, h, commands) = job;
  processRgba(pixels, w, h, commands);
  // ui.ImageDescriptor expects premultiplied RGBA.
  for (int i = 3; i < pixels.length; i += 4) {
    final a = pixels[i];
    if (a == 255) continue;
    for (int q = i - 3; q < i; q++) {
      pixels[q] = (pixels[q] * a + 127) ~/ 255;
    }
  }
  return pixels;
}

class PhotoPainter extends CustomPainter {
  PhotoPainter(
    this.photo,
    this.edit,
    this.mask, [
    this.files = const {},
    this.original,
    this.originalMask,
  ]);
  final ui.Image? original, originalMask;
  final ui.Image photo;
  final Edit edit;
  final ui.Image? mask;
  final Map<String, ui.Image> files;

  @override
  void paint(Canvas canvas, Size size) {
    final raw = Size(photo.width.toDouble(), photo.height.toDouble());
    final view = PhotoViewport(edit, raw);
    final bounds = Offset.zero & size;
    canvas.save();
    canvas.clipRect(bounds);
    final cutout = edit.needsMask && (edit.manualMask || mask != null);
    if (cutout) {
      final bg = files[edit.wallpaper];
      if (edit.background == Backdrop.photo && bg != null) {
        drawCover(canvas, bg, bounds);
      } else if (edit.background != Backdrop.blur) {
        canvas.drawColor(edit.background.color, BlendMode.srcOver);
      }
    }
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / view.out.width, size.height / view.out.height);
    if (view.horizontal != 0 || view.vertical != 0) {
      canvas.transform(
        (Matrix4.identity()
              ..setEntry(3, 0, view.horizontal / view.out.width)
              ..setEntry(3, 1, view.vertical / view.out.height))
            .storage,
      );
    }
    if (edit.mirror) canvas.scale(-1, 1);
    canvas.rotate(view.angle);
    canvas.scale(view.zoom);
    canvas.translate(-view.center.dx, -view.center.dy);
    final rect = Offset.zero & raw;
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = ColorFilter.matrix(edit.matrix);
    if (cutout) {
      if (edit.background == Backdrop.blur) {
        final sigma = raw.shortestSide * (edit.settings['bgBlur'] ?? 38) / 2000;
        canvas.drawImage(
          photo,
          Offset.zero,
          paint
            ..imageFilter = ui.ImageFilter.blur(
              sigmaX: sigma,
              sigmaY: sigma,
              tileMode: TileMode.clamp,
            ),
        );
        paint.imageFilter = null;
      }
      if (edit.background == Backdrop.locked &&
          original != null &&
          originalMask != null) {
        // Outside the union of the before/after silhouettes keep straight
        // background edges. Vacated areas use the underlying warped pixels.
        canvas.drawImage(original!, Offset.zero, paint);
        canvas.saveLayer(rect, Paint());
        canvas.drawImage(photo, Offset.zero, paint);
        final m = originalMask!;
        canvas.drawImageRect(
          m,
          Rect.fromLTWH(0, 0, m.width.toDouble(), m.height.toDouble()),
          rect,
          Paint()
            ..blendMode = BlendMode.dstIn
            ..filterQuality = FilterQuality.medium,
        );
        canvas.restore();
      }
      canvas.saveLayer(rect, Paint());
    }
    canvas.drawImage(photo, Offset.zero, paint);
    if (cutout) {
      canvas.saveLayer(rect, Paint()..blendMode = BlendMode.dstIn);
      if (edit.manualMask) {
        canvas.drawRect(rect, Paint()..color = Colors.white);
      } else {
        final m = mask!;
        canvas.drawImageRect(
          m,
          Rect.fromLTWH(0, 0, m.width.toDouble(), m.height.toDouble()),
          rect,
          Paint()..filterQuality = FilterQuality.medium,
        );
      }
      for (final s in edit.strokes.where((s) => s.brush.matte)) {
        final line = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = s.radius * raw.shortestSide * 2
          ..color = Colors.white.withValues(alpha: s.opacity)
          ..blendMode = s.brush == Brush.remove
              ? BlendMode.dstOut
              : BlendMode.srcOver;
        Offset pos(Offset p) => Offset(p.dx * raw.width, p.dy * raw.height);
        if (s.filled) {
          canvas.drawPath(
            Path()
              ..addPolygon(s.path.map(pos).toList(), true)
              ..fillType = PathFillType.evenOdd,
            line..style = PaintingStyle.fill,
          );
        } else if (s.path.length == 1) {
          canvas.drawCircle(
            pos(s.path.first),
            line.strokeWidth / 2,
            line..style = PaintingStyle.fill,
          );
        } else {
          canvas.drawPath(
            Path()..addPolygon(s.path.map(pos).toList(), false),
            line,
          );
        }
      }
      canvas.restore();
      canvas.restore();
    }
    canvas.restore();
    drawContent(canvas, size, edit, files);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PhotoPainter old) =>
      old.photo != photo ||
      old.edit != edit ||
      old.mask != mask ||
      old.files != files;
}

Future<Uint8List> png(ui.Image image) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) throw StateError('PNG encoding failed');
  return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
}

Uint8List _jpeg((Uint8List, int, int, int) job) {
  final (bytes, w, h, quality) = job;
  return img.encodeJpg(
    img.Image.fromBytes(
      width: w,
      height: h,
      bytes: bytes.buffer,
      bytesOffset: bytes.offsetInBytes,
      numChannels: 4,
    ),
    quality: quality,
  );
}

Future<Uint8List> renderPng(ui.Image photo, Edit edit, ui.Image? mask) =>
    renderPhoto(photo, edit, mask);

Future<Uint8List> renderPhoto(
  ui.Image photo,
  Edit edit,
  ui.Image? mask, {
  Map<String, ui.Image> files = const {},
  int? jpegQuality,
  int? limit,
}) async {
  if (mask == null && edit.needsPortrait) {
    throw StateError('Missing portrait mask');
  }
  if (edit.images.any((key) => !files.containsKey(key))) {
    throw StateError('Missing layer');
  }
  final original = edit.outputSize(photo.width, photo.height);
  final ratio = limit == null
      ? 1.0
      : math.min(1.0, limit / original.longestSide);
  final size = Size(
    math.max(1, (original.width * ratio).roundToDouble()),
    math.max(1, (original.height * ratio).roundToDouble()),
  );
  final prepared = await processPhoto(photo, edit.commands());
  ui.Image? matte;
  try {
    if (edit.needsPortrait) {
      matte = await processPhoto(mask!, edit.commands(matte: true));
    }
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    if (jpegQuality != null) canvas.drawColor(Colors.white, BlendMode.src);
    PhotoPainter(prepared, edit, matte, files, photo, mask).paint(canvas, size);
    final picture = recorder.endRecording();
    try {
      final result = await picture.toImage(
        size.width.toInt(),
        size.height.toInt(),
      );
      try {
        if (jpegQuality == null) return await png(result);
        final bytes = (await result.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        return await compute(_jpeg, (
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          result.width,
          result.height,
          jpegQuality,
        ));
      } finally {
        result.dispose();
      }
    } finally {
      picture.dispose();
    }
  } finally {
    prepared.dispose();
    matte?.dispose();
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
    if (!mask.confidences.any((value) => value >= .5)) {
      throw StateError('No foreground found');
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
