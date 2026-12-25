import 'dart:io';
import 'dart:ui';
import 'dart:math' as math;

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:path_provider/path_provider.dart';

import 'edit.dart';
import 'render.dart';

enum Beauty {
  natural,
  slim,
  small,
  chin,
  eyes,
  nose,
  lips,
  skin,
  light,
  circles,
  blush,
  contour,
  teeth,
  brows,
  liner,
  eyeShadow,
  clarity,
  smile,
  lipVolume,
  forehead,
}

/// Face coordinates stay in memory. A draft records only ordinary brush edits.
class Portrait {
  const Portrait(this.box, this.image, this.marks, [this.lines = const {}]);
  final Map<FaceContourType, List<Offset>> lines;
  // Join both edges with the shortest seam, independent of SDK winding.
  List<Offset>? outline(FaceContourType a, FaceContourType b) {
    final top = lines[a], bottom = lines[b];
    if (top == null || bottom == null || top.length < 2 || bottom.length < 2) {
      return null;
    }
    final reverse =
        (top.last - bottom.last).distance +
            (top.first - bottom.first).distance <
        (top.last - bottom.first).distance + (top.first - bottom.last).distance;
    return [...top, ...(reverse ? bottom.reversed : bottom)];
  }

  final Rect box;
  final Size image;
  final Map<FaceLandmarkType, Offset> marks;
  Offset normalized(Offset p) =>
      Offset(p.dx / image.width, p.dy / image.height);
  Offset get center => normalized(box.center);

  List<Stroke> enhance(Beauty feature, double amount, int color) {
    final radius = math.min(2.0, box.width / image.shortestSide);
    Offset pos(double x, double y) =>
        box.topLeft + Offset(x * box.width, y * box.height);
    final result = <Stroke>[];
    void dab(
      Brush tool,
      Offset at,
      double r,
      double alpha, {
      int? tint,
      Offset? end,
    }) {
      result.add(
        Stroke(tool, r * radius, (alpha * amount).clamp(0.0, 1.0), [
          normalized(at),
          if (end != null) normalized(end),
        ], color: tint ?? color),
      );
    }

    final eyes = [
      marks[FaceLandmarkType.leftEye] ?? pos(.7, .42),
      marks[FaceLandmarkType.rightEye] ?? pos(.30, .42),
    ];
    final axis = eyes.first - eyes.last;
    final right = axis.dx.abs() < 1
        ? const Offset(1, 0)
        : axis / (axis.distance * axis.dx.sign);
    final down = Offset(-right.dy, right.dx);
    void trace(
      Brush b,
      List<Offset> points,
      double r,
      double strength, {
      bool filled = false,
      int? tint,
    }) {
      result.add(
        Stroke(
          b,
          r * radius,
          (strength * amount).clamp(0, 1),
          points.map(normalized).toList(),
          filled: filled,
          color: tint ?? color,
        ),
      );
    }

    List<Offset> eyelid(int i) {
      final outline =
          lines[i == 0 ? FaceContourType.leftEye : FaceContourType.rightEye];
      if (outline != null && outline.length >= 8 && outline.length.isEven) {
        final mid = outline.length ~/ 2;
        final one = outline.sublist(0, mid + 1),
            two = [...outline.sublist(mid), outline.first];
        double depth(List<Offset> line) => line.fold<double>(
          0,
          (acc, p) => acc + p.dx * down.dx + p.dy * down.dy,
        );
        return depth(one) < depth(two) ? one : two;
      }
      return [
        for (final v in [-1.0, -.5, 0.0, .5, 1.0])
          eyes[i] +
              right * (v * box.width * .082) -
              down * (.033 * box.width * (1 - v * v)),
      ];
    }

    final lips = Offset.lerp(
      marks[FaceLandmarkType.leftMouth] ?? pos(.66, .76),
      marks[FaceLandmarkType.rightMouth] ?? pos(.34, .76),
      .5,
    )!;
    final cheeks = [
      marks[FaceLandmarkType.leftCheek] ?? pos(.75, .62),
      marks[FaceLandmarkType.rightCheek] ?? pos(.25, .62),
    ];
    void skin(double power) {
      dab(Brush.smooth, pos(.5, .48), .56, power);
      for (final c in cheeks) {
        dab(Brush.smooth, c, .23, power * .5);
      }
    }

    void slim(double power) {
      for (final x in [.12, .88]) {
        dab(
          Brush.push,
          pos(x, .68),
          .32,
          power,
          end: pos(x < .5 ? .20 : .80, .66),
        );
      }
    }

    switch (feature) {
      case Beauty.natural:
        skin(.7);
        dab(Brush.light, pos(.5, .5), .57, .22);
        slim(.28);
      case Beauty.slim:
        slim(.7);
      case Beauty.small:
        dab(Brush.pinch, box.center, .78, .48);
      case Beauty.chin:
        dab(Brush.push, pos(.5, .94), .26, .85, end: pos(.5, .85));
      case Beauty.eyes:
        for (final eye in eyes) {
          dab(Brush.grow, eye, .175, .82);
        }
      case Beauty.nose:
        dab(
          Brush.slim,
          marks[FaceLandmarkType.noseBase] ?? pos(.5, .6),
          .17,
          .93,
        );
      case Beauty.lips:
        final upper = outline(
          FaceContourType.upperLipTop,
          FaceContourType.upperLipBottom,
        );
        final lower = outline(
          FaceContourType.lowerLipTop,
          FaceContourType.lowerLipBottom,
        );
        if (upper != null && lower != null) {
          for (final region in [upper, lower]) {
            trace(Brush.tint, region, .004, .88, filled: true);
          }
          break;
        }
        dab(
          Brush.tint,
          lips,
          .075,
          .74,
          tint: color,
          end: Offset.lerp(
            lips,
            marks[FaceLandmarkType.leftMouth] ?? lips,
            .60,
          ),
        );
        dab(
          Brush.tint,
          lips,
          .075,
          .66,
          tint: color,
          end: Offset.lerp(
            lips,
            marks[FaceLandmarkType.rightMouth] ?? lips,
            .60,
          ),
        );
      case Beauty.skin:
        skin(1);
      case Beauty.light:
        dab(Brush.light, box.center, .55, .58);
      case Beauty.circles:
        for (final eye in eyes) {
          final under = eye + down * (box.height * .08);
          dab(Brush.smooth, under, .105, .75);
          dab(Brush.light, under, .105, .48);
        }
      case Beauty.blush:
        for (final c in cheeks) {
          dab(Brush.tint, c, .16, .39);
        }
      case Beauty.contour:
        for (final x in [.13, .87]) {
          dab(Brush.shade, pos(x, .72), .17, .45);
        }
        dab(Brush.light, pos(.5, .50), .12, .36);
      case Beauty.teeth:
        final mouth = outline(
          FaceContourType.upperLipBottom,
          FaceContourType.lowerLipTop,
        );
        if (mouth != null) {
          trace(Brush.whiten, mouth, .004, .85, filled: true);
        } else {
          dab(Brush.whiten, lips, .052, .84);
        }
      case Beauty.brows:
        for (int i = 0; i < 2; i++) {
          final region = i == 0
              ? outline(
                  FaceContourType.leftEyebrowTop,
                  FaceContourType.leftEyebrowBottom,
                )
              : outline(
                  FaceContourType.rightEyebrowTop,
                  FaceContourType.rightEyebrowBottom,
                );
          if (region != null) {
            trace(Brush.shade, region, .004, .85, filled: true);
          } else {
            trace(
              Brush.shade,
              [for (final p in eyelid(i)) p - down * (box.height * .075)],
              .028,
              .8,
            );
          }
        }
      case Beauty.liner:
        for (int i = 0; i < 2; i++) {
          trace(Brush.paint, eyelid(i), .009, .78, tint: 0xff251b1b);
        }
      case Beauty.eyeShadow:
        for (int i = 0; i < 2; i++) {
          trace(
            Brush.tint,
            [for (final p in eyelid(i)) p - down * (box.width * .026)],
            .036,
            .5,
          );
        }
      case Beauty.clarity:
        for (final eye in eyes) {
          dab(Brush.detail, eye, .104, .85);
          dab(Brush.light, eye, .08, .3);
        }
      case Beauty.smile:
        for (final corner in [
          marks[FaceLandmarkType.leftMouth] ?? pos(.66, .76),
          marks[FaceLandmarkType.rightMouth] ?? pos(.34, .76),
        ]) {
          dab(
            Brush.push,
            corner,
            .106,
            .7,
            end: corner - down * (.031 * box.height),
          );
        }
      case Beauty.lipVolume:
        dab(Brush.grow, lips, .15, .76);
      case Beauty.forehead:
        final at = pos(.5, .18);
        dab(Brush.push, at, .36, .42, end: at + down * (box.height * .05));
    }
    return result;
  }
}

Future<List<Portrait>> detectPortraits(File source) async {
  final detector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      performanceMode: FaceDetectorMode.accurate,
      minFaceSize: .08,
    ),
  );
  final dir = await (await getTemporaryDirectory()).createTemp('portraits-');
  try {
    final input = File('${dir.path}/detect.png');
    final image = await decodePhoto(source, limit: 1280);
    final size = Size(image.width.toDouble(), image.height.toDouble());
    try {
      await input.writeAsBytes(await png(image));
    } finally {
      image.dispose();
    }
    final sourceImage = InputImage.fromFilePath(input.path);
    final faces = await detector.processImage(sourceImage);
    // Contour mode can return just the largest face. Never drop other
    // faces or attach a contour to a different person in a group shot.
    final shapes = <Face, Map<FaceContourType, List<Offset>>>{};
    if (faces.isNotEmpty) {
      final contourDetector = FaceDetector(
        options: FaceDetectorOptions(
          enableContours: true,
          performanceMode: FaceDetectorMode.accurate,
        ),
      );
      try {
        for (final outline in await contourDetector.processImage(sourceImage)) {
          Face? match;
          double best = .5;
          for (final f in faces) {
            final overlap = f.boundingBox.intersect(outline.boundingBox);
            if (overlap.isEmpty || shapes.containsKey(f)) continue;
            final common = overlap.width * overlap.height;
            final union =
                f.boundingBox.width * f.boundingBox.height +
                outline.boundingBox.width * outline.boundingBox.height -
                common;
            if (common / union > best) {
              best = common / union;
              match = f;
            }
          }
          if (match != null) {
            shapes[match] = {
              for (final c in outline.contours.entries)
                if (c.value != null)
                  c.key: [
                    for (final p in c.value!.points)
                      Offset(p.x.toDouble(), p.y.toDouble()),
                  ],
            };
          }
        }
      } catch (_) {
        // The landmark-only path remains usable when contour mode fails.
      } finally {
        await contourDetector.close();
      }
    }
    faces.sort((a, b) => a.boundingBox.left.compareTo(b.boundingBox.left));
    return [
      for (final f in faces)
        if (f.boundingBox.width > 0 && f.boundingBox.height > 0)
          Portrait(f.boundingBox, size, {
            for (final entry in f.landmarks.entries)
              if (entry.value != null)
                entry.key: Offset(
                  entry.value!.position.x.toDouble(),
                  entry.value!.position.y.toDouble(),
                ),
          }, shapes[f] ?? const {}),
    ];
  } finally {
    await dir.delete(recursive: true);
    await detector.close();
  }
}
