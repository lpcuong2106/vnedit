import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import 'edit.dart';
import 'render.dart';
import 'text.dart';

/// Coalesces slider events, with at most one full raster job in flight.
/// The last successful frame stays visible while the next one is prepared.
class PhotoStage extends StatefulWidget {
  const PhotoStage({
    super.key,
    required this.image,
    required this.mask,
    required this.files,
    required this.edit,
    required this.comparing,
  });
  final ui.Image image;
  final ui.Image? mask;
  final Map<String, ui.Image> files;
  final Edit edit;
  final bool comparing;
  @override
  State<PhotoStage> createState() => _PhotoStageState();
}

class _PhotoStageState extends State<PhotoStage> {
  ui.Image? result, matte;
  Timer? timer;
  bool running = false, failed = false;
  int epoch = 0;
  List<double> commands = const [], maskCommands = const [];
  @override
  void initState() {
    super.initState();
    schedule(true);
  }

  @override
  void didUpdateWidget(PhotoStage old) {
    super.didUpdateWidget(old);
    if (widget.edit != old.edit ||
        old.mask != widget.mask ||
        old.image != widget.image) {
      schedule(old.mask != widget.mask || old.image != widget.image);
    }
  }

  void schedule(bool force) {
    final next = widget.edit.commands();
    final nextMask = widget.edit.needsPortrait
        ? widget.edit.commands(matte: true)
        : const <double>[];
    if (!force &&
        listEquals(next, commands) &&
        listEquals(nextMask, maskCommands)) {
      return;
    }
    epoch++;
    commands = next;
    maskCommands = nextMask;
    timer?.cancel();
    failed = false;
    if (next.isEmpty) {
      result?.dispose();
      result = null;
      matte?.dispose();
      matte = null;
    } else if (!running) {
      timer = Timer(const Duration(milliseconds: 40), refresh);
    }
  }

  Future<void> refresh() async {
    if (!mounted || commands.isEmpty) return;
    running = true;
    final current = epoch,
        source = widget.image.clone(),
        mask = widget.mask?.clone(),
        fx = maskCommands;
    ui.Image? output, cutout;
    try {
      output = await processPhoto(source, commands);
      if (mask != null && fx.isNotEmpty) cutout = await processPhoto(mask, fx);
      if (mounted && epoch == current) {
        result?.dispose();
        matte?.dispose();
        result = output;
        matte = cutout;
        output = null;
        cutout = null;
      }
    } catch (_) {
      if (mounted && epoch == current) failed = true;
    } finally {
      source.dispose();
      mask?.dispose();
      output?.dispose();
      cutout?.dispose();
      running = false;
      if (mounted) {
        if (current != epoch && commands.isNotEmpty) {
          timer = Timer(Duration.zero, refresh);
        }
        setState(() {});
      }
    }
  }

  @override
  void dispose() {
    epoch++;
    timer?.cancel();
    result?.dispose();
    matte?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.comparing ? const Edit() : widget.edit;
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(
          painter: PhotoPainter(
            widget.comparing ? widget.image : (result ?? widget.image),
            e,
            matte ?? widget.mask,
            widget.files,
            widget.image,
            widget.mask,
          ),
        ),
        if (!widget.comparing && (running || (timer?.isActive ?? false)))
          const Align(
            alignment: Alignment.bottomCenter,
            child: LinearProgressIndicator(color: lime, minHeight: 2),
          ),
        if (failed && !widget.comparing)
          Center(
            child: TextButton(
              onPressed: () => setState(() => schedule(true)),
              child: Text(context.tr('Thử xem lại', 'Retry preview')),
            ),
          ),
      ],
    );
  }
}

class GuidePainter extends CustomPainter {
  GuidePainter(
    this.view,
    this.points,
    this.radius,
    this.marker,
    this.grid,
    this.filled,
    this.color,
  );
  final PhotoViewport view;
  final List<Offset> points;
  final Offset? marker;
  final double radius;
  final bool grid, filled;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white60;
    if (grid) {
      for (final f in [1 / 3, 2 / 3]) {
        canvas.drawLine(
          Offset(size.width * f, 0),
          Offset(size.width * f, size.height),
          paint,
        );
        canvas.drawLine(
          Offset(0, size.height * f),
          Offset(size.width, size.height * f),
          paint,
        );
      }
    }
    Offset local(Offset point) {
      final n = view.display(point);
      return Offset(n.dx * size.width, n.dy * size.height);
    }

    if (marker != null) {
      final at = local(marker!);
      canvas.drawCircle(
        at,
        12,
        paint
          ..color = Colors.black54
          ..strokeWidth = 4,
      );
      canvas.drawCircle(
        at,
        12,
        paint
          ..color = lime
          ..strokeWidth = 2,
      );
      canvas.drawCircle(at, 2, paint..style = PaintingStyle.fill);
    }
    if (points.isEmpty) return;
    final r =
        radius *
        view.image.shortestSide *
        view.zoom *
        size.width /
        view.out.width;
    final end = local(points.last);
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: .38)
      ..strokeWidth = r * 2;
    if (filled) {
      final shape = Path()
        ..addPolygon(points.map(local).toList(), true)
        ..fillType = PathFillType.evenOdd;
      canvas.drawPath(shape, ink..style = PaintingStyle.fill);
      canvas.drawPath(
        shape,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = lime,
      );
      return;
    }
    if (points.length == 1) {
      canvas.drawCircle(end, r, ink..style = PaintingStyle.fill);
    } else {
      canvas.drawPath(
        Path()..addPolygon(points.map(local).toList(), false),
        ink,
      );
    }
    canvas.drawCircle(
      end,
      r,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.black54,
    );
    canvas.drawCircle(
      end,
      r,
      paint
        ..strokeWidth = 1.5
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(GuidePainter old) => true;
}
