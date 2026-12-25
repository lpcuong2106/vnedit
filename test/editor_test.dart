import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:vnedit/edit.dart';
import 'package:vnedit/main.dart';
import 'package:vnedit/projects.dart';
import 'package:vnedit/render.dart';

Future<ui.Image> solid(int w, int h, ui.Color color) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(color, ui.BlendMode.src);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(w, h);
  } finally {
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Crop ratios use orientation and never expand the photo', () {
    expect(const Edit(turns: 1).outputSize(400, 300), const ui.Size(300, 400));
    expect(
      const Edit(frame: Frame.portrait).outputSize(400, 300),
      const ui.Size(240, 300),
    );
    expect(
      const Edit(frame: Frame.story).outputSize(1, 1),
      const ui.Size(1, 1),
    );
  });
  test('History truncates abandoned changes and respects the memory cap', () {
    final h = Timeline();
    h.commit(const Edit(look: Look.mono));
    h.undo();
    expect(h.canRedo, true);
    h.redo();
    expect(h.current.look, Look.mono);
    h.undo();
    h.commit(const Edit(mirror: true));
    expect(h.canRedo, false);
    for (int i = 0; i < 120; i++) {
      h.commit(h.current.change(turns: i));
    }
    for (int i = 0; i < 99; i++) {
      h.undo();
    }
    expect(h.canUndo, false);
  });
  test(
    'Draft round-trip preserves recipe and leaves original untouched',
    () async {
      final dir = await Directory.systemTemp.createTemp();
      addTearDown(() => dir.delete(recursive: true));
      final p = Project(dir);
      await p.source.writeAsBytes([1, 2, 3]);
      const change = Edit(
        look: Look.amber,
        background: Backdrop.mint,
        turns: 1,
        mirror: true,
        strength: 75,
      );
      p.save(const Edit());
      p.save(change);
      expect((await p.read()).toJson(), change.toJson());
      expect(await p.source.readAsBytes(), [1, 2, 3]);
    },
  );
  test('Rendered PNG preserves color and rotates dimensions', () async {
    final source = await solid(8, 4, const ui.Color(0xffff0000));
    addTearDown(source.dispose);
    final bytes = await renderPng(source, const Edit(turns: 1), null);
    final codec = await ui.instantiateImageCodec(bytes);
    addTearDown(codec.dispose);
    final result = (await codec.getNextFrame()).image;
    addTearDown(result.dispose);
    expect([result.width, result.height], [4, 8]);
    expect((await result.toByteData())!.buffer.asUint8List().take(4), [
      255,
      0,
      0,
      255,
    ]);
  });
  test('Matte blends background or produces a transparent PNG', () async {
    final source = await solid(12, 10, const ui.Color(0xff00ff00));
    addTearDown(source.dispose);
    final mask = await solid(6, 5, const ui.Color(0x00000000));
    addTearDown(mask.dispose);
    for (final bg in [Backdrop.transparent, Backdrop.rose]) {
      final bytes = await renderPng(source, Edit(background: bg), mask);
      final codec = await ui.instantiateImageCodec(bytes);
      addTearDown(codec.dispose);
      final result = (await codec.getNextFrame()).image;
      addTearDown(result.dispose);
      expect(
        (await result.toByteData())!.buffer.asUint8List().take(4),
        bg == Backdrop.transparent ? [0, 0, 0, 0] : [246, 186, 192, 255],
      );
    }
  });
  testWidgets('Compact home can switch from Vietnamese to English', (
    tester,
  ) async {
    tester.view.physicalSize = const ui.Size(320, 650);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const Vnedit(language: 'vi'));
    await tester.pumpAndSettle();
    expect(find.text('Chỉnh ảnh'), findsOneWidget);
    await tester.tap(find.text('VI'));
    await tester.pumpAndSettle();
    expect(find.text('AI cutout'), findsOneWidget);
    expect(find.text('Edit photo'), findsOneWidget);
  });
  testWidgets('Filter chooser offers a sample before requesting photos', (
    tester,
  ) async {
    tester.view.physicalSize = const ui.Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const Vnedit(language: 'vi'));
    await tester.pumpAndSettle();

    final filter = find.bySemanticsLabel(RegExp('Chọn bộ lọc Amber'));
    expect(filter, findsOneWidget);
    await tester.tap(filter);
    await tester.pumpAndSettle();
    expect(find.text('Dùng với ảnh của tôi'), findsOneWidget);
    expect(find.text('Thử trên ảnh mẫu'), findsOneWidget);
  });
}
