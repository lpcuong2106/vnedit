import 'package:material_ui/material_ui.dart';

import 'edit.dart';
import 'text.dart';

/// Graph the exact Bézier offsets used for luminance in the native renderer.
/// Horizontal positions are fixed, so each handle needs only a vertical drag.
class ToneCurve extends StatelessWidget {
  const ToneCurve({
    super.key,
    required this.edit,
    required this.preview,
    required this.commit,
  });
  final Edit edit;
  final ValueChanged<Edit> preview, commit;
  static const keys = ['black', 'mid', 'white'];
  @override
  Widget build(BuildContext context) {
    final values = [for (final key in keys) edit.value(key)];
    return SizedBox(
      height: 108,
      child: LayoutBuilder(
        builder: (ctx, box) => Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _CurvePainter(values)),
            for (final (i, k) in keys.indexed)
              Positioned(
                left: (box.maxWidth - 48) * i / 2,
                top: _y(i / 2, values[i], box.maxHeight) - 24,
                child: Semantics(
                  button: true,
                  label: [
                    context.tr('Điểm đen', 'Blacks'),
                    context.tr('Trung độ', 'Midtones'),
                    context.tr('Điểm trắng', 'Whites'),
                  ][i],
                  value: '${values[i]}',
                  increasedValue: '${(values[i] + 5).clamp(-100, 100)}',
                  decreasedValue: '${(values[i] - 5).clamp(-100, 100)}',
                  onIncrease: () =>
                      commit(edit.set(k, (values[i] + 5).clamp(-100, 100))),
                  onDecrease: () =>
                      commit(edit.set(k, (values[i] - 5).clamp(-100, 100))),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onDoubleTap: () => commit(edit.set(k, 0)),
                    onVerticalDragUpdate: (e) => preview(
                      edit.set(
                        k,
                        (values[i] - e.delta.dy * 3).round().clamp(-100, 100),
                      ),
                    ),
                    onVerticalDragEnd: (_) => commit(edit),
                    onVerticalDragCancel: () => commit(edit),
                    child: const SizedBox.square(dimension: 48),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

double _y(double x, num value, double h) =>
    24 + (h - 48) * (1 - (x + value * 90 / 25500).clamp(0, 1));

class _CurvePainter extends CustomPainter {
  _CurvePainter(this.values);
  final List<int> values;
  @override
  void paint(Canvas c, Size size) {
    final grid = Paint()
      ..color = Colors.white12
      ..strokeWidth = 1;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = lime
      ..strokeWidth = 2;
    double x(double v) => 24 + (size.width - 48) * v;
    for (int i = 0; i <= 4; i++) {
      final u = x(i / 4), v = _y(i / 4, 0, size.height);
      c.drawLine(Offset(u, 14), Offset(u, size.height - 14), grid);
      c.drawLine(Offset(24, v), Offset(size.width - 24, v), grid);
    }
    c.drawLine(
      Offset(24, size.height - 24),
      Offset(size.width - 24, 24),
      grid..color = Colors.white30,
    );
    final path = Path();
    for (int i = 0; i <= 100; i++) {
      final t = i / 100;
      final value =
          values[0] * (1 - t) * (1 - t) +
          2 * t * (1 - t) * values[1] +
          t * t * values[2];
      final v = _y(t, value, size.height);
      if (i == 0) {
        path.moveTo(x(t), v);
      } else {
        path.lineTo(x(t), v);
      }
    }
    c.drawPath(path, line);
    for (int i = 0; i < 3; i++) {
      final point = Offset(x(i / 2), _y(i / 2, values[i], size.height));
      c.drawCircle(point, 6, Paint()..color = ink);
      c.drawCircle(point, 6, line);
    }
  }

  @override
  bool shouldRepaint(_CurvePainter old) => true;
}
