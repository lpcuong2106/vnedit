import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vnedit/edit.dart';

import 'dart:ui' as ui;

void main() {
  test('Heal replaces a red object from surrounding green pixels', () {
    final bytes = Uint8List(4 * 21 * 21);
    for (int i = 0; i < 21 * 21; i++) {
      bytes[i * 4 + 1] = 255;
      bytes[i * 4 + 3] = 255;
    }
    bytes[220 * 4] = 255;
    bytes[220 * 4 + 1] = 0;
    const edit = Edit(
      strokes: [
        Stroke(Brush.heal, .2, 1, [ui.Offset(.5, .5)]),
      ],
    );
    processRgba(bytes, 21, 21, edit.commands());
    expect(bytes.sublist(4 * 220, 4 * 221), [0, 255, 0, 255]);
  });
}
