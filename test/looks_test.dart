import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:vnedit/edit.dart';
import 'package:vnedit/render.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Each look has one collection, one sample and a distinct grade', () {
    final all = Collection.values.expand((group) => group.looks);
    expect(all, unorderedEquals(Look.values.skip(1)));
    expect(
      all.map((look) => Edit(look: look).matrix.toString()).toSet(),
      hasLength(30),
    );
    for (final look in all) {
      expect(File(look.asset).existsSync(), true, reason: look.title);
      final draft = Edit(look: look, strength: 63);
      expect(Edit.fromJson(draft.toJson()).matrix, draft.matrix);
    }
  });
  test(
    'Zero strength preserves manual edits and all grades preserve alpha',
    () {
      const original = Edit(
        tone: (light: 5, contrast: -13, saturation: 20, warmth: 29),
      );
      for (final look in Look.values) {
        expect(
          original.change(look: look, strength: 0).matrix,
          original.matrix,
        );
        expect(original.change(look: look).matrix.sublist(15), [0, 0, 0, 1, 0]);
      }
    },
  );
  test('New grades blend linearly from the manual edit to full strength', () {
    for (final look in Look.values.where((look) => look.grade != null)) {
      final edit = Edit(look: look);
      final half = edit.change(strength: 50).matrix;
      final normal = const Edit().matrix;
      for (int i = 0; i < 20; i++) {
        expect(half[i], closeTo((normal[i] + edit.matrix[i]) / 2, 1e-10));
      }
    }
  });
  test('PNG pixels follow neutral shadow and highlight endpoints for every new grade', () async {
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawColor(const ui.Color(0xff000000), ui.BlendMode.src);
    canvas.drawRect(
      const ui.Rect.fromLTWH(4, 0, 4, 4),
      ui.Paint()..color = const ui.Color(0xffffffff),
    );
    final picture = rec.endRecording();
    final image = await picture.toImage(8, 4);
    addTearDown(picture.dispose);
    addTearDown(image.dispose);
    for (final look in Look.values) {
      final grade = look.grade;
      if (grade == null) continue;
      final bytes = await renderPng(image, Edit(look: look), null);
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = (await codec.getNextFrame()).image;
      final pixels = await frame.toByteData();
      for (int i = 0; i < 3; i++) {
        expect(
          pixels!.getUint8(i),
          closeTo(grade.black[i].clamp(0, 255), 1),
          reason: look.title,
        );
        expect(
          pixels.getUint8(24 + i),
          closeTo(grade.white[i].clamp(0, 255), 1),
          reason: look.title,
        );
      }
      frame.dispose();
      codec.dispose();
    }
  });
}
