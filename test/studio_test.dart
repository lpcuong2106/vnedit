import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as image;
import 'package:vnedit/collage.dart';
import 'package:vnedit/edit.dart';
import 'package:vnedit/portrait.dart';
import 'package:vnedit/projects.dart';
import 'package:vnedit/render.dart';

const center = ui.Offset(.5, .5);
Uint8List gradient(int edge) {
  final bytes = Uint8List(edge * edge * 4);
  for (int i = 0; i < edge * edge; i++) {
    bytes.setAll(i * 4, [
      (i % edge) * 200 ~/ edge,
      20 + (i ~/ edge) * 190 ~/ edge,
      i * 7 % 256,
      255,
    ]);
  }
  return bytes;
}

Future<ui.Image> solid(int w, int h, int color) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(ui.Color(color), ui.BlendMode.src);
  final picture = recorder.endRecording();
  final photo = await picture.toImage(w, h);
  picture.dispose();
  addTearDown(photo.dispose);
  return photo;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('V1 drafts load, V2 retains layers/paths, reusable colors omit location data', () async {
    final dir = await Directory.systemTemp.createTemp('vn-studio');
    addTearDown(() => dir.delete(recursive: true));
    final project = Project(dir);
    final data = const Edit().toJson()
      ..removeWhere(
        (k, _) => [
          'settings',
          'strokes',
          'layers',
          'wallpaper',
          'border',
        ].contains(k),
      );
    await project.recipe.writeAsString(
      jsonEncode({'version': 1, 'edit': data}),
    );
    final base = await project.read();
    expect(base.commands(), isEmpty);
    final changed = base
        .change(
          strokes: const [
            Stroke(Brush.clone, .2, .72, [
              center,
              ui.Offset(.45, .38),
            ], delta: ui.Offset(.3, -.2)),
          ],
          layers: const [
            PhotoLayer(ElementKind.text, 'Gió mùa', turn: 25, outline: true),
          ],
          frame: Frame.classic,
          look: Look.peach,
        )
        .set('grain', 34)
        .set('zoom', 22)
        .set('hsl2', 40);
    project.save(changed);
    final restored = await project.read();
    expect(restored.toJson(), changed.toJson());
    expect(
      restored.colorsOnly.toJson(),
      const Edit(
        look: Look.peach,
        settings: {'grain': 34, 'hsl2': 40},
      ).toJson(),
    );
    expect(() => project.asset('../source'), throwsFormatException);
  });
  test('Brush coordinates round trip for each crop, rotation, mirror, straighten and zoom', () {
    for (final f in Frame.values) {
      for (int t = 0; t < 4; t++) {
        for (final mirror in [true, false]) {
          final e = Edit(
            turns: t,
            mirror: mirror,
            frame: f,
            settings: const {'zoom': 21, 'panX': -75, 'panY': 65, 'angle': -18},
          );
          final v = PhotoViewport(e, const ui.Size(900, 600));
          for (final point in [
            ui.Offset.zero,
            center,
            const ui.Offset(1, 1),
            const ui.Offset(.18, .73),
          ]) {
            expect(
              (v.display(v.source(point)) - point).distance,
              lessThan(1e-6),
            );
          }
        }
      }
    }
  });
  test(
    'Every brush makes a local edit, respects its mask and is deterministic',
    () {
      final raw = gradient(51);
      for (final b in Brush.values.where((item) => !item.matte)) {
        final edit = Edit(
          strokes: [
            Stroke(b, .28, .91, [
              const ui.Offset(.45, .5),
              const ui.Offset(.58, .52),
            ], delta: const ui.Offset(.2, .1)),
          ],
        );
        final edited = processRgba(
          Uint8List.fromList(raw),
          51,
          51,
          edit.commands(),
        );
        expect(edited, isNot(raw), reason: b.name);
        expect(edited.take(51 * 4), raw.take(51 * 4), reason: b.name);
        expect(
          edited,
          processRgba(Uint8List.fromList(raw), 51, 51, edit.commands()),
        );
      }
      expect(
        () => processRgba(raw, 51, 51, [...List.filled(40, 0.0), 2]),
        throwsStateError,
      );
    },
  );
  test(
    'Heal samples across the stroke and fills from available sides at the edge',
    () {
      const w = 51;
      final bytes = gradient(w);
      final before = Uint8List.fromList(bytes);
      for (int y = 10; y < 42; y++) {
        for (int x = 0; x <= 2; x++) {
          bytes.setAll(4 * (y * w + x), [255, 0, 0, 255]);
        }
      }
      const edit = Edit(
        strokes: [
          Stroke(Brush.heal, .11, 1, [ui.Offset(.01, .20), ui.Offset(.01, .8)]),
        ],
      );
      processRgba(bytes, w, w, edit.commands());
      expect(bytes[4 * (25 * w)], lessThan(32));
      expect(bytes[4 * (25 * w) + 1], closeTo(before[4 * (25 * w) + 1], 2));
      expect(
        bytes.sublist(4 * (25 * w + 7), 4 * (25 * w + 50)),
        before.sublist(4 * (25 * w + 7), 4 * (25 * w + 50)),
      );
    },
  );
  test(
    'Every global adjustment changes a representative photo, HSL targets red',
    () {
      final bytes = gradient(37);
      for (final setting in adjustments) {
        final e = const Edit().set(setting, 65);
        expect(
          processRgba(Uint8List.fromList(bytes), 37, 37, e.commands()),
          isNot(bytes),
          reason: setting,
        );
      }
      final target = Uint8List.fromList([
        255,
        0,
        0,
        255,
        0,
        255,
        0,
        255,
        90,
        90,
        90,
        255,
      ]);
      processRgba(target, 3, 1, const Edit().set('hsl0', 100).commands());
      expect(target[1], greaterThan(100));
      expect(target.skip(4), [0, 255, 0, 255, 90, 90, 90, 255]);
    },
  );
  test(
    'Each portrait action targets the selected face and can be undone together',
    () {
      const person = Portrait(
        ui.Rect.fromLTWH(12, 15, 75, 92),
        ui.Size(240, 120),
        {},
      );
      for (final b in Beauty.values) {
        final strokes = person.enhance(b, .6, 0xffdb3566);
        final timeline = Timeline()..commit(Edit(strokes: strokes));
        expect(strokes, isNotEmpty);
        final raw = gradient(120);
        final changed = processRgba(
          Uint8List.fromList(raw),
          120,
          120,
          timeline.current.commands(),
        );
        expect(changed, isNot(raw), reason: b.name);
        for (int y = 0; y < 120; y++) {
          final i = (y * 120 + 99) * 4;
          expect(changed.sublist(i, i + 4), raw.sublist(i, i + 4));
        }
        timeline.undo();
        expect(timeline.current.strokes, isEmpty);
      }
    },
  );
  test('PNG and JPEG exports replay native edits, overlays, borders and mask refinement', () async {
    final photo = await solid(120, 80, 0xff00ff00);
    final mark = await solid(32, 32, 0xff0000ff);
    const e = Edit(
      strokes: [
        Stroke(Brush.paint, .17, 1, [center], color: 0xff0000),
      ],
      layers: [
        PhotoLayer(
          ElementKind.photo,
          'asset-1',
          center: ui.Offset(.25, .5),
          size: .20,
        ),
      ],
      settings: {'border': 40},
      border: 0xffaa66cc,
    );
    final png = image.decodePng(
      await renderPhoto(photo, e, null, files: {'asset-1': mark}),
    )!;
    expect(png.getPixel(60, 40).r, 255);
    expect(png.getPixel(30, 40).b, 255);
    expect(png.getPixel(1, 1).r, 170);
    final jpg = image.decodeJpg(
      await renderPhoto(
        photo,
        e,
        null,
        files: {'asset-1': mark},
        limit: 60,
        jpegQuality: 94,
      ),
    )!;
    expect([jpg.width, jpg.height], [60, 40]);
    expect(jpg.getPixel(30, 20).r, greaterThan(220));
    final mask = await solid(12, 8, 0xffffffff);
    const cut = Edit(
      background: Backdrop.transparent,
      strokes: [
        Stroke(Brush.remove, .3, 1, [center]),
        Stroke(Brush.preserve, .08, 1, [center]),
      ],
    );
    final result = image.decodePng(await renderPng(photo, cut, mask))!;
    expect(result.getPixel(60, 40).a, 255);
    expect(result.getPixel(76, 40).a, 0);
    expect(result.getPixel(8, 8).a, 255);
  });
  test(
    'Manual cutout exports and restores alpha without a detected portrait',
    () async {
      final photo = await solid(120, 80, 0xff00ff00);
      final cut = const Edit(
        background: Backdrop.transparent,
        strokes: [
          Stroke(Brush.remove, .3, 1, [center]),
          Stroke(Brush.preserve, .08, 1, [center]),
        ],
      ).set('manualMask', 1);
      final restored = Edit.fromJson(jsonDecode(jsonEncode(cut.toJson())));
      expect(restored.needsPortrait, false);
      final result = image.decodePng(await renderPng(photo, restored, null))!;
      expect(result.getPixel(60, 40).a, 255);
      expect(result.getPixel(76, 40).a, 0);
      expect(result.getPixel(8, 8).a, 255);
      expect(restored.colorsOnly.manualMask, false);
    },
  );
  test('Closed selection fills a concave region, survives JSON and protects the notch', () {
    const original = Edit(
      strokes: [
        Stroke(
          Brush.paint,
          .08,
          1,
          [
            ui.Offset(.15, .15),
            ui.Offset(.85, .15),
            ui.Offset(.85, .35),
            ui.Offset(.35, .35),
            ui.Offset(.35, .85),
            ui.Offset(.15, .85),
          ],
          color: 0x123456,
          filled: true,
        ),
      ],
    );
    final state = Edit.fromJson(jsonDecode(jsonEncode(original.toJson())));
    final pixels = gradient(100);
    final before = Uint8List.fromList(pixels);
    processRgba(pixels, 100, 100, state.commands());
    for (final (x, y) in [(23, 60), (65, 23)]) {
      final k = (y * 100 + x) * 4;
      expect(pixels.sublist(k, k + 4), [18, 52, 86, 255]);
    }
    for (final (x, y) in [(57, 61), (5, 7), (94, 23)]) {
      final k = (y * 100 + x) * 4;
      expect(pixels.sublist(k, k + 4), before.sublist(k, k + 4));
    }
  });
  test(
    'Lipstick follows both lips with either contour winding and protects teeth',
    () {
      const face = Portrait(
        ui.Rect.fromLTWH(20, 10, 60, 80),
        ui.Size(100, 100),
        {},
        {
          FaceContourType.upperLipTop: [ui.Offset(40, 65), ui.Offset(60, 65)],
          FaceContourType.upperLipBottom: [
            ui.Offset(40, 69),
            ui.Offset(60, 69),
          ],
          FaceContourType.lowerLipTop: [ui.Offset(40, 73), ui.Offset(60, 73)],
          FaceContourType.lowerLipBottom: [
            ui.Offset(60, 77),
            ui.Offset(40, 77),
          ],
        },
      );
      final raw = gradient(100);
      final before = Uint8List.fromList(raw);
      final lips = Edit(strokes: face.enhance(Beauty.lips, .8, 0xffe02345));
      processRgba(raw, 100, 100, lips.commands());
      for (final y in [64, 67, 71, 75, 79]) {
        final i = (y * 100 + 50) * 4;
        final changed = raw[i] != before[i];
        expect(changed, y == 67 || y == 75, reason: 'row $y');
      }
    },
  );
  test('Grid layouts fit 2–9 photos with no holes or overlapping cells', () {
    for (int n = 2; n <= 9; n++) {
      for (final style in Layout.values) {
        const size = ui.Size(300, 450);
        final rects = tiles(n, size, style);
        expect(rects, hasLength(n));
        double area = 0;
        for (final (i, r) in rects.indexed) {
          expect(r.isEmpty, false);
          expect(
            rects
                .skip(i + 1)
                .any(
                  (other) =>
                      r.intersect(other).width > 1e-6 &&
                      r.intersect(other).height > 1e-6,
                ),
            false,
          );
          area += r.width * r.height;
        }
        expect(area, closeTo(300 * 450, .01));
      }
    }
  });
}
