import 'dart:io';
import 'dart:ui';
import 'dart:math' as math;

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:path_provider/path_provider.dart';

import 'edit.dart';
import 'render.dart';

enum Figure {
  slim('Thon dáng', 'Slim'),
  waist('Eo', 'Waist'),
  curves('Đường cong', 'Curves'),
  height('Chiều cao', 'Height'),
  neck('Cổ', 'Neck'),
  shoulders('Vai', 'Shoulders'),
  arms('Bắp tay', 'Arms'),
  muscle('Cơ bắp', 'Muscles'),
  legLength('Dài chân', 'Leg length'),
  legs('Thon chân', 'Slim legs'),
  posture('Dáng đứng', 'Posture');

  const Figure(this.vi, this.en);
  final String vi, en;
  String get key => 'body.$name';
}

typedef Joint = PoseLandmarkType;

/// The warp is measured in the subject's shoulder span, not the canvas width.
class Body {
  const Body(this.size, this.points);
  final Size size;
  final Map<Joint, Offset> points;
  bool get valid => [
    Joint.leftShoulder,
    Joint.rightShoulder,
    Joint.leftHip,
    Joint.rightHip,
  ].every(points.containsKey);
  bool supports(Figure f) =>
      valid &&
      switch (f) {
        Figure.legLength || Figure.legs || Figure.height => [
          Joint.leftKnee,
          Joint.rightKnee,
        ].any(points.containsKey),
        Figure.muscle || Figure.arms => [
          Joint.leftElbow,
          Joint.rightElbow,
        ].any(points.containsKey),
        _ => true,
      };
  List<Stroke> shape(Figure f, double power) {
    if (!supports(f) || power == 0) return [];
    final result = <Stroke>[];
    Offset mid(Joint a, Joint b) => (points[a]! + points[b]!) / 2;
    final top = mid(Joint.leftShoulder, Joint.rightShoulder);
    final hip = mid(Joint.leftHip, Joint.rightHip);
    final span = math.max(
      (points[Joint.leftShoulder]! - points[Joint.rightShoulder]!).distance,
      (hip - top).distance * .56,
    );
    if (span < 2) return [];
    final waist = Offset.lerp(top, hip, .69)!;
    final direction = (hip - top).direction - math.pi / 2;
    void warp(
      Offset p,
      double r,
      double x,
      double y, {
      bool shift = false,
      double? angle,
    }) {
      result.add(
        Stroke(
          shift ? Brush.shift : Brush.axis,
          r * span / size.shortestSide,
          power.abs().clamp(0, 1),
          [Offset(p.dx / size.width, p.dy / size.height)],
          delta: Offset(x, y) * power.sign,
          color: 32768 + ((angle ?? direction) * 10000).round(),
        ),
      );
    }

    switch (f) {
      case Figure.slim:
        warp(waist, 1.32, -.27, 0);
      case Figure.waist:
        warp(waist, .79, -.46, 0);
      case Figure.curves:
        warp(waist, .65, -.37, 0);
        warp(hip, .73, .27, 0);
      case Figure.height:
        warp(hip, 2.35, 0, .19);
      case Figure.neck:
        warp(top - (hip - top) * .14, .4, -.38, .22);
      case Figure.shoulders:
        warp(top, .96, .29, 0);
      case Figure.posture:
        final correction = (hip.dx - top.dx) / span;
        warp(top, 1.04, correction.clamp(-.32, .32), -.12, shift: true);
      case Figure.legLength:
      case Figure.legs:
      case Figure.arms:
      case Figure.muscle:
        final arm = f == Figure.arms || f == Figure.muscle;
        for (final (a, b, c)
            in arm
                ? [
                    (Joint.leftShoulder, Joint.leftElbow, Joint.leftWrist),
                    (Joint.rightShoulder, Joint.rightElbow, Joint.rightWrist),
                  ]
                : [
                    (Joint.leftHip, Joint.leftKnee, Joint.leftAnkle),
                    (Joint.rightHip, Joint.rightKnee, Joint.rightAnkle),
                  ]) {
          final end = points[b];
          if (end == null) continue;
          if (f == Figure.legLength) {
            warp(end, 1.06, 0, .19);
            continue;
          }
          void reshape(Offset start, Offset finish) {
            for (final fraction in [.25, .55, .8]) {
              warp(
                Offset.lerp(start, finish, fraction)!,
                arm ? .29 : .35,
                f == Figure.muscle ? .31 : -.30,
                0,
                angle: (finish - start).direction - math.pi / 2,
              );
            }
          }

          reshape(points[a]!, end);
          if (points[c] != null && f != Figure.muscle) reshape(end, points[c]!);
        }
    }
    return result;
  }
}

Future<Body?> detectBody(File file) async {
  final dir = await (await getTemporaryDirectory()).createTemp('figure-');
  final detector = PoseDetector(
    options: PoseDetectorOptions(mode: PoseDetectionMode.single),
  );
  try {
    final source = await decodePhoto(file, limit: 1280);
    final size = Size(source.width.toDouble(), source.height.toDouble());
    final input = File('${dir.path}/body.png');
    try {
      await input.writeAsBytes(await png(source));
    } finally {
      source.dispose();
    }
    final poses = await detector.processImage(InputImage.fromFile(input));
    if (poses.isEmpty) return null;
    final body = Body(size, {
      for (final p in poses.first.landmarks.values)
        if (p.likelihood >= .45) p.type: Offset(p.x, p.y),
    });
    return body.valid ? body : null;
  } finally {
    await dir.delete(recursive: true);
    await detector.close();
  }
}
