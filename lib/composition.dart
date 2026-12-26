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
  Icons.flight_rounded,
  Icons.beach_access_rounded,
  Icons.landscape_rounded,
  Icons.camera_alt_rounded,
  Icons.favorite_border,
  Icons.diamond_outlined,
  Icons.celebration_outlined,
  Icons.local_cafe_outlined,
  Icons.spa_rounded,
  Icons.filter_vintage,
  Icons.waves_rounded,
  Icons.water_drop_outlined,
  Icons.arrow_circle_right,
  Icons.add_circle_outline,
  Icons.change_history,
  Icons.hexagon_outlined,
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

// Normalized coordinates and a fixed seed reproduce the same pattern at export.
void drawAtmosphere(Canvas canvas, Size size, Edit edit) {
  final rect = Offset.zero & size;
  final short = size.shortestSide;
  for (final key in [
    'dark',
    'bright',
    'sun',
    'leak',
    'flash',
    'sculpt',
    'bokeh',
    'stars',
    'rainbow',
  ]) {
    final strength = edit.value('fx.$key') / 100;
    if (strength <= 0) continue;
    final paint = Paint()..blendMode = BlendMode.screen;
    void glow(Offset p, double radius, Color color, double intensity) {
      paint.shader = ui.Gradient.radial(p, radius, [
        color.withValues(alpha: strength * intensity),
        color.withValues(alpha: 0),
      ]);
      canvas.drawRect(rect, paint);
    }

    switch (key) {
      case 'dark':
      case 'bright':
        final dark = key == 'dark';
        final color = Color(
          edit.settings['fx.$key.color'] ?? (dark ? 0xff4362b8 : 0xffef9674),
        );
        canvas.drawRect(
          rect,
          paint
            ..blendMode = dark ? BlendMode.screen : BlendMode.multiply
            ..color = color.withValues(alpha: strength * .48),
        );
      case 'sun':
        glow(rect.topRight, short * 1.45, const Color(0xffff8321), .8);
        glow(
          Offset(size.width * .85, size.height * .14),
          short * .35,
          const Color(0xffffde90),
          .85,
        );
      case 'leak':
        paint.shader = ui.Gradient.linear(
          rect.bottomLeft,
          Offset(size.width * .52, size.height * .82),
          [
            for (final c in [0xfffa2841, 0xaaff953d, 0x00ff3c10])
              Color(c).withValues(alpha: Color(c).a * strength),
          ],
          [0, .34, 1],
        );
        canvas.drawRect(rect, paint);
      case 'flash':
        glow(rect.center, size.longestSide * .7, Colors.white, .66);
      case 'sculpt':
        paint.shader = ui.Gradient.linear(
          rect.centerLeft,
          rect.centerRight,
          [
            Colors.white.withValues(alpha: strength * .54),
            Colors.transparent,
            Colors.black.withValues(alpha: strength * .63),
          ],
          [0, .55, 1],
        );
        canvas.drawRect(rect, paint..blendMode = BlendMode.overlay);
      case 'rainbow':
        paint.shader = ui.Gradient.radial(
          rect.bottomLeft,
          short * 1.35,
          [
            for (final c in [
              0x007d49fa,
              0x998a59ff,
              0x9973c8ff,
              0x996cf492,
              0x99fff377,
              0x99ff6851,
              0x00ff6851,
            ])
              Color(c).withValues(alpha: Color(c).a * strength),
          ],
          [.52, .55, .57, .59, .61, .63, .66],
        );
        canvas.drawRect(rect, paint);
      case 'bokeh':
      case 'stars':
        final random = math.Random(43);
        final star = key == 'stars';
        for (int i = 0; i < 36; i++) {
          final p = Offset(
            size.width * random.nextDouble(),
            size.height * random.nextDouble(),
          );
          final r = short * (.01 + random.nextDouble() * (star ? .025 : .088));
          final c = const [
            Color(0xffffd696),
            Color(0xfffff5ee),
            Color(0xffb2cfff),
          ][i % 3];
          if (star) {
            final path = Path();
            for (int j = 0; j < 8; j++) {
              final v =
                  p +
                  Offset.fromDirection(
                    math.pi * j / 4,
                    j.isEven ? r : r * .145,
                  );
              if (j == 0) {
                path.moveTo(v.dx, v.dy);
              } else {
                path.lineTo(v.dx, v.dy);
              }
            }
            canvas.drawPath(
              path..close(),
              paint..color = c.withValues(alpha: strength),
            );
          } else {
            paint.shader = ui.Gradient.radial(
              p,
              r,
              [
                .18,
                .21,
                .39,
                .0,
              ].map((a) => c.withValues(alpha: a * strength)).toList(),
              [0, .77, .88, 1],
            );
            canvas.drawCircle(p, r, paint);
          }
        }
    }
  }
}

void drawContent(
  Canvas canvas,
  Size size,
  Edit edit,
  Map<String, ui.Image> files,
) {
  drawAtmosphere(canvas, size, edit);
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
        fontFamily:
            icon?.fontFamily ??
            switch (layer.font) {
              Lettering.serif => 'serif',
              Lettering.mono => 'monospace',
              _ => 'BeVietnamPro',
            },
        fontStyle: layer.font == Lettering.italic
            ? FontStyle.italic
            : FontStyle.normal,
        shadows: layer.shadow
            ? [
                Shadow(
                  color: Colors.black.withValues(alpha: layer.opacity * .72),
                  offset: Offset(width * .025, width * .04),
                  blurRadius: width * .06,
                ),
              ]
            : null,
        package: icon?.fontPackage,
        fontWeight: icon == null && layer.font != Lettering.plain
            ? FontWeight.w700
            : FontWeight.normal,
        height: 1.14,
      );
      bool plate = layer.background != 0;
      void draw(TextStyle style) {
        final p = TextPainter(
          text: TextSpan(text: label, style: style),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: size.width * .96);
        if (plate) {
          plate = false;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: p.width + width * .22,
                height: p.height + width * .12,
              ),
              Radius.circular(width * .08),
            ),
            Paint()
              ..color = Color(layer.background)
                  .withValues(alpha: layer.opacity * .84),
          );
        }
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
