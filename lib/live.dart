import 'dart:io';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart'
    as ml;
import 'package:material_ui/material_ui.dart';

import 'edit.dart';
import 'portrait.dart';
import 'text.dart';

/// The camera stream is mirrored for the viewfinder only. Re-detect landmarks
/// on the final high-resolution photo so edits are saved in source coordinates.
class LiveStyle {
  Beauty? beauty;
  bool stars = false, drawing = false, mirror = false;
  final paths = <List<Offset>>[];
  bool get tracking => beauty != null || stars;
  bool get enabled => tracking || paths.isNotEmpty;
  Future<Edit> apply(File file) async {
    final faces = tracking ? await detectPortraits(file) : <Portrait>[];
    Edit result = Edit(
      strokes: [
        for (final path in paths)
          if (path.isNotEmpty)
            Stroke(Brush.paint, .005, .96, [
              for (final p in path) mirror ? Offset(1 - p.dx, p.dy) : p,
            ], color: 0xffd2fc70),
      ],
      layers: [
        if (stars)
          for (final face in faces)
            PhotoLayer(
              ElementKind.icon,
              '2',
              center: face.normalized(face.box.topRight).clampUnit(),
              size: (face.box.width / face.image.shortestSide * .31).clamp(
                .05,
                .27,
              ),
              color: 0xfff5d780,
            ),
      ],
    );
    final item = beauty;
    if (item != null) {
      for (final (i, face) in faces.indexed) {
        result = result.retouch(
          item.key(i, FaceSide.both),
          55,
          face.enhance(item, .55, item.pigment),
        );
      }
    }
    return result;
  }
}

extension on Offset {
  Offset clampUnit() => Offset(dx.clamp(.06, .94), dy.clamp(.06, .94));
}

class FaceStream {
  ml.FaceDetector? detector;
  bool processing = false;
  int last = 0;
  Future<void> dispose() async {
    await detector?.close();
    detector = null;
  }

  Future<List<Rect>?> read(CameraController camera, CameraImage image) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (processing || now - last < 125) return null;
    last = now;
    processing = true;
    try {
      final front =
          camera.description.lensDirection == CameraLensDirection.front;
      final position = const {
        DeviceOrientation.portraitUp: 0,
        DeviceOrientation.landscapeLeft: 90,
        DeviceOrientation.portraitDown: 180,
        DeviceOrientation.landscapeRight: 270,
      }[camera.value.deviceOrientation]!;
      final angle = Platform.isIOS
          ? camera.description.sensorOrientation
          : (camera.description.sensorOrientation +
                    (front ? position : -position) +
                    360) %
                360;
      final rotation = ml.InputImageRotationValue.fromRawValue(angle);
      if (rotation == null || image.planes.length != 1) {
        throw const FormatException();
      }
      final plane = image.planes.single;
      final size = Size(image.width.toDouble(), image.height.toDouble());
      final input = ml.InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: ml.InputImageMetadata(
          size: size,
          rotation: rotation,
          format: Platform.isIOS
              ? ml.InputImageFormat.bgra8888
              : ml.InputImageFormat.nv21,
          bytesPerRow: plane.bytesPerRow,
        ),
      );
      detector ??= ml.FaceDetector(
        options: ml.FaceDetectorOptions(minFaceSize: .13),
      );
      final faces = await detector!.processImage(input);
      final display = angle % 180 == 0 ? size : size.flipped;
      return [
        for (final f in faces)
          Rect.fromLTWH(
            (front ? display.width - f.boundingBox.right : f.boundingBox.left) /
                display.width,
            f.boundingBox.top / display.height,
            f.boundingBox.width / display.width,
            f.boundingBox.height / display.height,
          ),
      ];
    } finally {
      processing = false;
    }
  }
}

class LiveOverlay extends StatelessWidget {
  const LiveOverlay(this.style, this.boxes, this.redraw, {super.key});
  final LiveStyle style;
  final List<Rect> boxes;
  final VoidCallback redraw;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final size = bounds.biggest;
      Offset unit(Offset p) => Offset(
        (p.dx / size.width).clamp(0, 1),
        (p.dy / size.height).clamp(0, 1),
      );
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: style.drawing
            ? (d) {
                style.paths.add([unit(d.localPosition)]);
                redraw();
              }
            : null,
        onPanUpdate: style.drawing
            ? (d) {
                if (style.paths.isNotEmpty) {
                  style.paths.last.add(unit(d.localPosition));
                  redraw();
                }
              }
            : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (final b in boxes) ...[
              if (style.beauty != null)
                Positioned.fromRect(
                  rect: Rect.fromLTWH(
                    b.left * size.width,
                    b.top * size.height,
                    b.width * size.width,
                    b.height * size.height,
                  ),
                  child: ClipOval(
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: .65, sigmaY: .65),
                      child: CustomPaint(painter: _Makeup(style.beauty!)),
                    ),
                  ),
                ),
              if (style.stars)
                Positioned(
                  left: (b.right * size.width - b.width * size.width * .15)
                      .clamp(0, size.width * .84),
                  top: (b.top * size.height - b.width * size.width * .15).clamp(
                    0,
                    size.height * .88,
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: const Color(0xfff5d780),
                    size: b.width * size.width * .31,
                  ),
                ),
            ],
            CustomPaint(painter: _Sketch(style.paths)),
          ],
        ),
      );
    },
  );
}

class _Makeup extends CustomPainter {
  _Makeup(this.beauty);
  final Beauty beauty;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0x12ffead2);
    canvas.drawRect(Offset.zero & size, p);
    if (beauty == Beauty.natural) return;
    final w = size.width, h = size.height;
    if (beauty == Beauty.peach) {
      for (final x in [.24, .76]) {
        final c = Offset(w * x, h * .61);
        canvas.drawCircle(
          c,
          w * .17,
          Paint()
            ..shader = ui.Gradient.radial(c, w * .17, [
              const Color(0x6aff7960),
              const Color(0x00ff7955),
            ]),
        );
      }
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * .5, h * .76),
        width: w * .25,
        height: h * .056,
      ),
      Paint()
        ..color = beauty == Beauty.glam
            ? const Color(0x65aa123f)
            : const Color(0x52ed6240),
    );
  }

  @override
  bool shouldRepaint(_Makeup old) => old.beauty != beauty;
}

class _Sketch extends CustomPainter {
  _Sketch(this.paths);
  final List<List<Offset>> paths;
  @override
  void paint(Canvas canvas, Size size) {
    for (final path in paths) {
      canvas.drawPath(
        Path()..addPolygon([
          for (final p in path) Offset(p.dx * size.width, p.dy * size.height),
        ], false),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = lime
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = size.shortestSide * .01,
      );
    }
  }

  @override
  bool shouldRepaint(_Sketch old) => true;
}
