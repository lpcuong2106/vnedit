import 'dart:io';
import 'dart:ui';
import 'dart:math' as math;

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:path_provider/path_provider.dart';

import 'edit.dart';
import 'render.dart';

enum FaceSide { both, left, right }

enum Zone {
  auto('Chỉnh nhanh', 'Quick'),
  eyes('Mắt', 'Eyes'),
  skin('Da', 'Skin'),
  shape('Dáng mặt', 'Shape'),
  brows('Chân mày', 'Brows'),
  nose('Mũi', 'Nose'),
  mouth('Môi & răng', 'Lips & teeth'),
  makeup('Trang điểm', 'Makeup'),
  hair('Tóc', 'Hair');

  const Zone(this.vi, this.en);
  final String vi, en;
  bool get paired => this == Zone.eyes || this == Zone.brows;
  Iterable<Beauty> get tools => Beauty.values.where((b) => b.zone == this);
}

enum Beauty {
  natural(Zone.auto, 'Tự nhiên', 'Natural'),
  fresh(Zone.auto, 'Trong trẻo', 'Fresh'),
  glam(Zone.auto, 'Sắc sảo', 'Glam'),
  peach(Zone.auto, 'Đào ngọt', 'Peach'),
  studio(Zone.auto, 'Chân dung', 'Studio'),
  eyeCare(Zone.auto, 'Mắt tươi', 'Eye refresh'),
  softSkin(Zone.auto, 'Da & môi', 'Skin & lips'),
  eyes(Zone.eyes, 'Kích thước', 'Size', signed: true),
  eyeWidth(Zone.eyes, 'Chiều ngang', 'Width', signed: true),
  eyeHeight(Zone.eyes, 'Độ mở', 'Opening', signed: true),
  distance(Zone.eyes, 'Khoảng cách', 'Spacing', signed: true),
  eyeLevel(Zone.eyes, 'Cao thấp', 'Position', signed: true),
  tilt(Zone.eyes, 'Độ nghiêng', 'Tilt', signed: true),
  inner(Zone.eyes, 'Khóe trong', 'Inner corner', signed: true),
  outer(Zone.eyes, 'Đuôi mắt', 'Outer corner', signed: true),
  upper(Zone.eyes, 'Mí trên', 'Upper lid', signed: true),
  lower(Zone.eyes, 'Mí dưới', 'Lower lid', signed: true),
  iris(Zone.eyes, 'Tròng mắt', 'Iris size', signed: true),
  clarity(Zone.eyes, 'Mắt sáng', 'Bright eyes'),
  circles(Zone.eyes, 'Quầng thâm', 'Dark circles'),
  crows(Zone.eyes, 'Nhăn đuôi mắt', 'Crow’s feet'),
  dolly(Zone.eyes, 'Bọng mắt cười', 'Under-eye glow'),
  contacts(Zone.eyes, 'Màu mắt', 'Contacts', colored: true),
  spark(Zone.eyes, 'Đốm sáng', 'Catchlight'),
  liner(Zone.eyes, 'Kẻ mắt', 'Eyeliner', colored: true),
  eyeShadow(Zone.eyes, 'Phấn mắt', 'Eye shadow', colored: true),
  lashes(Zone.eyes, 'Lông mi', 'Lashes', colored: true),
  mascara(Zone.eyes, 'Mascara', 'Mascara'),
  fold(Zone.eyes, 'Nếp mí', 'Crease'),
  skin(Zone.skin, 'Mịn da', 'Smooth'),
  light(Zone.skin, 'Sáng da', 'Brighten'),
  firm(Zone.skin, 'Săn chắc', 'Firm'),
  texture(Zone.skin, 'Kết cấu', 'Texture'),
  matte(Zone.skin, 'Giảm dầu', 'Mattify'),
  tone(Zone.skin, 'Tông da', 'Skin tint', colored: true),
  fair(Zone.skin, 'Trắng lạnh', 'Fair'),
  pearl(Zone.skin, 'Hồng ngọc', 'Pearl'),
  wrinkles(Zone.skin, 'Giảm nếp nhăn', 'Wrinkles'),
  lines(Zone.skin, 'Rãnh cười', 'Smile lines'),
  browLines(Zone.skin, 'Nếp trán', 'Forehead lines'),
  slim(Zone.shape, 'Thon mặt', 'Slim face'),
  small(Zone.shape, 'Mặt nhỏ', 'Small face'),
  head(Zone.shape, 'Thu đầu', 'Head size', signed: true),
  width(Zone.shape, 'Độ rộng', 'Width', signed: true),
  length(Zone.shape, 'Độ dài', 'Length', signed: true),
  chin(Zone.shape, 'Gọn cằm', 'Chin'),
  chinDepth(Zone.shape, 'Độ nhô cằm', 'Chin depth', signed: true),
  chinLength(Zone.shape, 'Dài cằm', 'Chin length', signed: true),
  jaw(Zone.shape, 'Góc hàm', 'Jaw', signed: true),
  temple(Zone.shape, 'Thái dương', 'Temples', signed: true),
  cheek(Zone.shape, 'Gò má', 'Cheekbones', signed: true),
  full(Zone.shape, 'Má đầy', 'Full cheeks'),
  forehead(Zone.shape, 'Hạ trán', 'Forehead'),
  brows(Zone.brows, 'Độ đậm', 'Definition'),
  straightBrow(Zone.brows, 'Mày ngang', 'Straight brows'),
  highBrow(Zone.brows, 'Cánh cung', 'Arched brows'),
  browColor(Zone.brows, 'Màu mày', 'Brow tint', colored: true),
  browHeight(Zone.brows, 'Độ cao', 'Height', signed: true),
  browWidth(Zone.brows, 'Chiều dài', 'Length', signed: true),
  browArch(Zone.brows, 'Độ cong', 'Arch', signed: true),
  browGap(Zone.brows, 'Khoảng cách', 'Spacing', signed: true),
  browSlant(Zone.brows, 'Độ nghiêng', 'Tilt', signed: true),
  browThick(Zone.brows, 'Độ dày', 'Thickness', signed: true),
  nose(Zone.nose, 'Gọn cánh', 'Slim nose'),
  bridge(Zone.nose, 'Sống mũi', 'Bridge'),
  noseLift(Zone.nose, 'Nâng mũi', 'Lift', signed: true),
  noseWidth(Zone.nose, 'Độ rộng', 'Width', signed: true),
  noseTip(Zone.nose, 'Đầu mũi', 'Tip', signed: true),
  noseLength(Zone.nose, 'Chiều dài', 'Length', signed: true),
  lips(Zone.mouth, 'Son môi', 'Lip tint', colored: true),
  velvetLip(Zone.mouth, 'Son lì', 'Velvet'),
  ombreLip(Zone.mouth, 'Lòng môi', 'Lip gradient'),
  lipVolume(Zone.mouth, 'Môi đầy', 'Volume'),
  mouthWidth(Zone.mouth, 'Độ rộng', 'Width', signed: true),
  upperLip(Zone.mouth, 'Môi trên', 'Upper lip', signed: true),
  lowerLip(Zone.mouth, 'Môi dưới', 'Lower lip', signed: true),
  mouthY(Zone.mouth, 'Nhân trung', 'Philtrum', signed: true),
  smile(Zone.mouth, 'Khóe cười', 'Smile'),
  teeth(Zone.mouth, 'Trắng răng', 'Whiten'),
  gloss(Zone.mouth, 'Bóng môi', 'Gloss'),
  foundation(Zone.makeup, 'Kem nền', 'Foundation', colored: true),
  blush(Zone.makeup, 'Má hồng', 'Blush', colored: true),
  contour(Zone.makeup, 'Tạo khối', 'Contour'),
  highlight(Zone.makeup, 'Bắt sáng', 'Highlight'),
  freckles(Zone.makeup, 'Tàn nhang', 'Freckles', colored: true),
  hairColor(Zone.hair, 'Màu tóc', 'Hair color', colored: true),
  roots(Zone.hair, 'Chân tóc', 'Roots', colored: true),
  streaks(Zone.hair, 'Gẩy sáng', 'Highlights', colored: true),
  hairTop(Zone.hair, 'Phồng đỉnh', 'Crown', signed: true),
  hairVolume(Zone.hair, 'Độ dày', 'Volume'),
  hairline(Zone.hair, 'Viền trán', 'Hairline', colored: true),
  hairTexture(Zone.hair, 'Độ bóng', 'Shine'),
  bangs(Zone.hair, 'Mái thưa', 'Fringe', colored: true);

  const Beauty(
    this.zone,
    this.vi,
    this.en, {
    this.signed = false,
    this.colored = false,
  });
  final Zone zone;
  final String vi, en;
  final bool signed, colored;
  int get pigment => switch (this) {
    Beauty.liner ||
    Beauty.lashes ||
    Beauty.browColor ||
    Beauty.freckles => 0xff40291f,
    Beauty.hairColor ||
    Beauty.roots ||
    Beauty.bangs ||
    Beauty.hairline => 0xff613b31,
    Beauty.contacts => 0xff638e91,
    Beauty.eyeShadow => 0xff9b5442,
    Beauty.streaks => 0xffdcaa7c,
    Beauty.foundation || Beauty.tone => 0xffe7b698,
    _ => 0xffde4762,
  };
  String key(int face, FaceSide side) =>
      'face.$face.$name.${zone.paired ? side.name : "both"}';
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

  List<Stroke> enhance(
    Beauty feature,
    double amount,
    int color, {
    FaceSide side = FaceSide.both,
  }) {
    if (amount == 0) return const [];
    final sign = amount.sign;
    amount = amount.abs().clamp(0, 1);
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

    final selected = [
      for (int i = 0; i < 2; i++)
        if (side == FaceSide.both ||
            (side == FaceSide.left) == (eyes[i].dx < eyes[1 - i].dx))
          i,
    ];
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

    void move(Offset at, double r, double x, double y) {
      result.add(
        Stroke(Brush.shift, r * radius, amount, [
          normalized(at),
        ], delta: (right * x + down * y) * sign),
      );
    }

    void scale(Offset at, double r, double x, double y) {
      result.add(
        Stroke(
          Brush.axis,
          r * radius,
          amount,
          [normalized(at)],
          delta: Offset(x, y) * sign,
          color: 32768 + (right.direction * 10000).round(),
        ),
      );
    }

    void mix(Beauty item, double factor, [int? pigment]) {
      result.addAll(
        enhance(item, amount * factor, pigment ?? item.pigment, side: side),
      );
    }

    final nose = marks[FaceLandmarkType.noseBase] ?? pos(.5, .6);
    switch (feature) {
      case Beauty.eyeCare:
        mix(Beauty.clarity, .9);
        mix(Beauty.circles, .82);
        mix(Beauty.crows, .79);
        mix(Beauty.spark, .55);
      case Beauty.softSkin:
        mix(Beauty.skin, .88);
        mix(Beauty.pearl, .43);
        mix(Beauty.lips, .6, 0xffd1555a);
      case Beauty.chinDepth:
        scale(pos(.5, .91), .21, .27, .26);
        dab(sign > 0 ? Brush.light : Brush.shade, pos(.5, .905), .114, .25);
      case Beauty.straightBrow:
        mix(Beauty.browArch, -.86);
        mix(Beauty.browWidth, .31);
        mix(Beauty.brows, .55);
      case Beauty.highBrow:
        mix(Beauty.browArch, .84);
        mix(Beauty.browSlant, .42);
        mix(Beauty.brows, .77);
      case Beauty.velvetLip:
        mix(Beauty.lips, .98, 0xffa43143);
        dab(Brush.matteSkin, lips, .107, .46);
      case Beauty.ombreLip:
        mix(Beauty.lips, .38, 0xfff68b82);
        dab(Brush.tint, lips, .054, .8, tint: 0xffbc2942);
      case Beauty.fresh:
        mix(Beauty.natural, .76);
        mix(Beauty.clarity, .8);
        mix(Beauty.circles, .6);
        mix(Beauty.gloss, .65);
      case Beauty.glam:
        mix(Beauty.contour, .84);
        mix(Beauty.liner, .93);
        mix(Beauty.lashes, .9);
        mix(Beauty.lips, .92, 0xffa12641);
        mix(Beauty.brows, .58);
      case Beauty.peach:
        mix(Beauty.pearl, .6);
        mix(Beauty.blush, .85, 0xfffe8963);
        mix(Beauty.eyeShadow, .72, 0xffc97955);
        mix(Beauty.lips, .8, 0xffed735a);
      case Beauty.studio:
        mix(Beauty.firm, .58);
        mix(Beauty.matte, .4);
        mix(Beauty.highlight, .6);
        mix(Beauty.teeth, .7);
        mix(Beauty.texture, .45);
      case Beauty.eyeWidth:
      case Beauty.eyeHeight:
      case Beauty.distance:
      case Beauty.eyeLevel:
      case Beauty.tilt:
      case Beauty.inner:
      case Beauty.outer:
      case Beauty.upper:
      case Beauty.lower:
      case Beauty.iris:
      case Beauty.crows:
      case Beauty.dolly:
      case Beauty.contacts:
      case Beauty.spark:
      case Beauty.lashes:
      case Beauty.mascara:
      case Beauty.fold:
      case Beauty.browColor:
      case Beauty.browHeight:
      case Beauty.browWidth:
      case Beauty.browArch:
      case Beauty.browGap:
      case Beauty.browSlant:
      case Beauty.browThick:
        for (final i in selected) {
          final eye = eyes[i];
          final dir = eye.dx > eyes[1 - i].dx ? 1.0 : -1.0;
          Offset at(double x, double y) =>
              eye + (right * (x * dir) + down * y) * box.width;
          final brow = at(.008, -.113);
          final lid = eyelid(i);
          switch (feature) {
            case Beauty.eyeWidth:
              scale(eye, .19, .38, 0);
            case Beauty.eyeHeight:
              scale(eye, .13, 0, .42);
            case Beauty.distance:
              move(eye, .16, dir * .22, 0);
            case Beauty.eyeLevel:
              move(eye, .16, 0, -.22);
            case Beauty.tilt:
              move(at(.076, 0), .105, 0, -.23);
              move(at(-.076, 0), .105, 0, .23);
            case Beauty.inner:
              move(at(-.085, 0), .084, -dir * .28, .05);
            case Beauty.outer:
              move(at(.09, 0), .09, dir * .14, -.30);
            case Beauty.upper:
              move(at(0, -.033), .072, 0, -.19);
            case Beauty.lower:
              move(at(0, .033), .072, 0, .19);
            case Beauty.iris:
              scale(eye, .057, .4, .4);
            case Beauty.crows:
              dab(Brush.smooth, at(.14, .003), .09, .98);
            case Beauty.dolly:
              dab(Brush.light, at(-.04, .062), .02, .59, end: at(.055, .062));
              dab(Brush.shade, at(-.03, .086), .014, .38, end: at(.06, .086));
            case Beauty.contacts:
              dab(Brush.tint, eye, .036, .86);
            case Beauty.spark:
              dab(
                Brush.paint,
                at(.012 * dir, -.012),
                .014,
                .95,
                tint: 0xffffffff,
              );
            case Beauty.lashes:
              for (final p in lid) {
                dab(
                  Brush.paint,
                  p,
                  .006,
                  .93,
                  end: p + (right * (dir * .014) - down * .028) * box.width,
                );
              }
            case Beauty.mascara:
              trace(Brush.shade, lid, .018, 1);
            case Beauty.fold:
              trace(
                Brush.shade,
                [for (final p in lid) p - down * (.026 * box.width)],
                .01,
                .68,
              );
            case Beauty.browColor:
              trace(
                Brush.dye,
                [at(-.089, -.096), brow, at(.065, -.12), at(.128, -.094)],
                .026,
                .9,
              );
            case Beauty.browHeight:
              move(brow, .124, 0, -.24);
            case Beauty.browWidth:
              scale(brow, .17, .3, 0);
            case Beauty.browArch:
              move(at(.04, -.12), .083, 0, -.25);
            case Beauty.browGap:
              move(brow, .14, dir * .23, 0);
            case Beauty.browSlant:
              move(at(.095, -.11), .088, 0, -.29);
            case Beauty.browThick:
              scale(brow, .095, 0, .47);
            default:
              throw StateError(feature.name);
          }
        }
      case Beauty.firm:
        for (final c in cheeks) {
          move(c, .25, 0, -.15);
          dab(Brush.smooth, c, .22, .48);
        }
      case Beauty.texture:
        dab(Brush.detail, box.center, .56, .85);
      case Beauty.matte:
        dab(Brush.matteSkin, box.center, .61, .86);
      case Beauty.tone:
        dab(Brush.tint, box.center, .64, .44);
      case Beauty.fair:
      case Beauty.pearl:
        dab(Brush.light, box.center, .66, .41);
        dab(
          Brush.tint,
          box.center,
          .62,
          .21,
          tint: feature == Beauty.fair ? 0xffdcdeff : 0xffffc1c9,
        );
      case Beauty.wrinkles:
        mix(Beauty.crows, .85);
        mix(Beauty.browLines, .85);
        mix(Beauty.lines, .65);
      case Beauty.lines:
        for (final x in [-1.0, 1.0]) {
          dab(
            Brush.smooth,
            pos(.5 + x * .11, .615),
            .067,
            .94,
            end: pos(.50 + x * .19, .76),
          );
        }
      case Beauty.browLines:
        dab(Brush.smooth, pos(.25, .19), .13, .9, end: pos(.75, .19));
      case Beauty.head:
        scale(pos(.5, .36), .88, -.25, -.25);
      case Beauty.width:
        scale(box.center, .79, .24, 0);
      case Beauty.length:
        scale(box.center, .91, 0, .21);
      case Beauty.chinLength:
        move(pos(.5, .96), .24, 0, .29);
      case Beauty.jaw:
      case Beauty.temple:
      case Beauty.cheek:
        final y = feature == Beauty.jaw
            ? .78
            : feature == Beauty.temple
            ? .325
            : .57;
        for (final d in [-1.0, 1.0]) {
          move(pos(.5 + d * (y > .7 ? .31 : .40), y), .24, d * .21, 0);
        }
      case Beauty.full:
        for (final c in cheeks) {
          scale(c, .235, .28, .24);
        }
      case Beauty.bridge:
        dab(
          Brush.light,
          nose,
          .051,
          .65,
          end: nose - down * (.176 * box.height),
        );
        for (final d in [-1.0, 1.0]) {
          final p = nose + right * (d * .067 * box.width);
          dab(Brush.shade, p, .041, .35, end: p - down * (.135 * box.height));
        }
      case Beauty.noseLift:
        move(nose, .13, 0, -.22);
      case Beauty.noseWidth:
        scale(nose, .195, .39, 0);
      case Beauty.noseTip:
        scale(nose, .093, .33, .37);
      case Beauty.noseLength:
        scale(nose - down * (.095 * box.height), .237, 0, .34);
      case Beauty.mouthWidth:
        scale(lips, .255, .35, 0);
      case Beauty.upperLip:
        move(lips - down * (.038 * box.width), .084, 0, -.19);
      case Beauty.lowerLip:
        move(lips + down * (.043 * box.width), .092, 0, .2);
      case Beauty.mouthY:
        move(lips, .217, 0, -.19);
      case Beauty.gloss:
        dab(Brush.light, lips + down * (.033 * box.width), .042, .88);
      case Beauty.foundation:
        skin(.42);
        dab(Brush.tint, box.center, .625, .31);
      case Beauty.highlight:
        for (final c in cheeks) {
          dab(Brush.light, c - down * (box.width * .036), .122, .44);
        }
        dab(Brush.light, nose, .077, .55);
      case Beauty.freckles:
        final random = math.Random(9);
        for (final c in cheeks) {
          for (int i = 0; i < 16; i++) {
            final point =
                c +
                Offset(
                      random.nextDouble() * .25 - .125,
                      random.nextDouble() * .1 - .07,
                    ) *
                    box.width;
            dab(
              Brush.paint,
              point,
              .006 + random.nextDouble() * .005,
              .36 + random.nextDouble() * .32,
            );
          }
        }
      case Beauty.hairColor:
      case Beauty.hairTexture:
        trace(
          feature == Beauty.hairColor ? Brush.dye : Brush.detail,
          [
            pos(.018, .44),
            pos(.02, .12),
            pos(.22, -.054),
            pos(.5, -.1),
            pos(.78, -.054),
            pos(.98, .12),
            pos(.982, .44),
          ],
          .235,
          .95,
        );
      case Beauty.roots:
        dab(Brush.dye, pos(.49, -.14), .17, .9, end: pos(.49, .02));
      case Beauty.streaks:
        for (final x in [.06, .13, .87, .94]) {
          trace(
            Brush.dye,
            [pos(.5 + (x - .5) * .55, -.1), pos(x, .08), pos(x - .025, .35)],
            .034,
            .92,
          );
        }
      case Beauty.hairTop:
        move(pos(.5, -.03), .46, 0, -.24);
      case Beauty.hairVolume:
        for (final d in [-1.0, 1.0]) {
          move(pos(.5 + d * .49, .12), .38, d * .2, -.07);
        }
      case Beauty.hairline:
        trace(
          Brush.dye,
          [
            pos(.12, .18),
            pos(.28, .065),
            pos(.5, .046),
            pos(.72, .065),
            pos(.88, .18),
          ],
          .077,
          .8,
        );
      case Beauty.bangs:
        for (int i = 0; i < 18; i++) {
          final x = .16 + .04 * i;
          trace(
            Brush.dye,
            [
              pos(x, .0),
              pos(x - .04, .13),
              pos(x - .02, .25 + .036 * math.sin(i)),
            ],
            .02,
            .92,
          );
        }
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
        for (final i in selected) {
          dab(sign > 0 ? Brush.grow : Brush.pinch, eyes[i], .175, .72);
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
        for (final i in selected) {
          final eye = eyes[i];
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
        for (final i in selected) {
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
        for (final i in selected) {
          trace(Brush.paint, eyelid(i), .009, .78, tint: color);
        }
      case Beauty.eyeShadow:
        for (final i in selected) {
          trace(
            Brush.tint,
            [for (final p in eyelid(i)) p - down * (box.width * .026)],
            .036,
            .5,
          );
        }
      case Beauty.clarity:
        for (final i in selected) {
          final eye = eyes[i];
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

Future<List<Portrait>> detectPortraits(
  File source, {
  bool contours = true,
}) async {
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
    if (contours && faces.isNotEmpty) {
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
