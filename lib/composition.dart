import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'edit.dart';

const stickers = [
  Icons.favorite_rounded,
  Icons.star_rounded,
  Icons.auto_awesome_rounded,
  Icons.local_florist,
  Icons.sunny,
  Icons.nightlight_round,
  Icons.bolt_rounded,
  Icons.cloud_rounded,
  Icons.arrow_forward_rounded,
  Icons.favorite_border_rounded,
  Icons.circle_outlined,
  Icons.check_circle_rounded,
  Icons.bubble_chart,
  Icons.music_note_rounded,
  Icons.pets_rounded,
  Icons.cake_rounded,
];

void drawCover(Canvas canvas, ui.Image image, Rect bounds, {Paint? paint}) {
  final original = Size(image.width.toDouble(), image.height.toDouble());
  final fit = applyBoxFit(BoxFit.cover, original, bounds.size);
  canvas.drawImageRect(
    image,
    Alignment.center.inscribe(fit.source, Offset.zero & original),
    bounds,
    paint ?? (Paint()..filterQuality = FilterQuality.medium),
  );
}

void drawContent(
  Canvas canvas,
  Size size,
  Edit edit,
  Map<String, ui.Image> files,
) {
  final short = size.shortestSide;
  for (final layer in edit.layers) {
    canvas.save();
    canvas.translate(
      size.width * layer.center.dx,
      size.height * layer.center.dy,
    );
    canvas.rotate(layer.turn * math.pi / 180);
    final width = short * layer.size;
    final color = Color(layer.color).withValues(alpha: layer.opacity);
    if (layer.kind == ElementKind.photo) {
      final input = files[layer.content];
      if (input != null) {
        final height = width * input.height / input.width;
        canvas.drawImageRect(
          input,
          Rect.fromLTWH(0, 0, input.width.toDouble(), input.height.toDouble()),
          Rect.fromCenter(center: Offset.zero, width: width, height: height),
          Paint()
            ..color = color
            ..blendMode = layer.blend
            ..filterQuality = FilterQuality.medium,
        );
      }
    } else {
      final icon = layer.kind == ElementKind.icon
          ? stickers[int.parse(layer.content)]
          : null;
      final label = icon == null
          ? layer.content
          : String.fromCharCode(icon.codePoint);
      final base = TextStyle(
        color: color,
        fontSize: icon == null ? width * .44 : width,
        fontFamily: icon?.fontFamily ?? 'BeVietnamPro',
        package: icon?.fontPackage,
        fontWeight: icon == null ? FontWeight.w700 : FontWeight.normal,
        height: 1.14,
      );
      void draw(TextStyle style) {
        final p = TextPainter(
          text: TextSpan(text: label, style: style),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: size.width * .96);
        p.paint(canvas, Offset(-p.width / 2, -p.height / 2));
        p.dispose();
      }

      if (layer.outline) {
        draw(
          base.copyWith(
            foreground: Paint()
              ..color =
                  (color.computeLuminance() > .24 ? Colors.black : Colors.white)
                      .withValues(alpha: layer.opacity)
              ..style = PaintingStyle.stroke
              ..strokeJoin = StrokeJoin.round
              ..strokeWidth = width * .05,
          ),
        );
      }
      draw(base);
    }
    canvas.restore();
  }
  final thickness = edit.value('border') * short / 800;
  if (thickness > 0) {
    canvas.drawRect(
      (Offset.zero & size).deflate(thickness / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..color = Color(edit.border),
    );
  }
}
