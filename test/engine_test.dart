import 'dart:typed_data';

import 'package:engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Native auto exposure lifts shadows and ignores transparent pixels', () {
    expect(autoTone(Uint8List.fromList([10, 10, 10, 255])).light, 32);
    expect(autoTone(Uint8List.fromList([255, 255, 255, 255])).light, -28);
    expect(autoTone(Uint8List.fromList([0, 0, 0, 0])).contrast, 0);
  });
}
