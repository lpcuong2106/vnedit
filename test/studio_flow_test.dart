import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vnedit/edit.dart';
import 'package:vnedit/editor.dart';
import 'package:vnedit/projects.dart';
import 'package:vnedit/stage.dart';

Future<Project> openEditor(
  WidgetTester tester,
  Tool first, {
  Brush brush = Brush.push,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('vn-flow-');
  final p = Project(dir);
  addTearDown(() => dir.deleteSync(recursive: true));
  File('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png')
      .copySync(p.source.path);
  p.source.copySync(p.thumb.path);
  p.save(const Edit());
  await tester.pumpWidget(
    MaterialApp(
      home: Editor(project: p, start: first, brush: brush),
    ),
  );
  for (int i = 0; i < 150 && find.byType(PhotoStage).evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.pumpAndSettle();
  expect(find.byType(PhotoStage), findsOneWidget);
  return p;
}

Future<void> waitForPixels(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 80));
  for (
    int i = 0;
    i < 150 && find.byType(LinearProgressIndicator).evaluate().isNotEmpty;
    i++
  ) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.pumpAndSettle();
  expect(find.text('Retry preview'), findsNothing);
}

void main() {
  testWidgets('Drag, undo, redo and export options on the mobile editor', (
    tester,
  ) async {
    final project = await openEditor(tester, Tool.brush, brush: Brush.heal);
    await tester.dragFrom(
      tester.getCenter(find.byType(PhotoStage)),
      const Offset(28, 14),
    );
    await waitForPixels(tester);
    final e = await tester.runAsync(project.read);
    expect(e!.strokes.single.brush, Brush.heal);
    expect(e.strokes.single.path.length, greaterThan(1));
    await tester.tap(find.byTooltip('Undo'));
    await waitForPixels(tester);
    expect((await tester.runAsync(project.read))!.strokes, isEmpty);
    await tester.tap(find.byTooltip('Redo'));
    await waitForPixels(tester);
    expect((await tester.runAsync(project.read))!.strokes.length, 1);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('JPEG'));
    await tester.pumpAndSettle();
    expect(find.text('Quality 92%'), findsOneWidget);
    expect(find.text('Save to library'), findsOneWidget);
  });
  testWidgets('Tool chooser, text insertion, placement and undo', (
    tester,
  ) async {
    final project = await openEditor(tester, Tool.adjust);
    await tester.tap(find.byTooltip('All tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Layers').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add text'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Vịnh Hạ Long');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.dragFrom(
      tester.getCenter(find.byType(PhotoStage)),
      const Offset(-43, 28),
    );
    await tester.pumpAndSettle();
    final saved = (await tester.runAsync(project.read))!;
    expect(saved.layers.single.content, 'Vịnh Hạ Long');
    expect(saved.layers.single.center.dx, lessThan(.5));
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(
      (await tester.runAsync(project.read))!.layers.single.center,
      const Offset(.5, .5),
    );
  });
  testWidgets('Manual cutout persists an eraser stroke and can undo it', (
    tester,
  ) async {
    final project = await openEditor(tester, Tool.cutout);
    await tester.tap(find.text('Manual cutout'));
    await tester.pumpAndSettle();
    await tester.dragFrom(
      tester.getCenter(find.byType(PhotoStage)),
      const Offset(36, 18),
    );
    await waitForPixels(tester);
    final saved = (await tester.runAsync(project.read))!;
    expect(saved.manualMask, true);
    expect(saved.strokes.single.brush, Brush.remove);
    await tester.tap(find.byTooltip('Undo'));
    await waitForPixels(tester);
    expect((await tester.runAsync(project.read))!.strokes, isEmpty);
    await tester.tap(find.byTooltip('Undo'));
    await waitForPixels(tester);
    expect(find.text('Manual cutout'), findsOneWidget);
  });
  testWidgets('Trace a lasso around an object and undo the selection', (
    tester,
  ) async {
    final project = await openEditor(tester, Tool.brush, brush: Brush.heal);
    await tester.tap(find.byTooltip('Lasso'));
    await tester.pumpAndSettle();
    final start =
        tester.getCenter(find.byType(PhotoStage)) - const Offset(30, 30);
    final stroke = await tester.startGesture(start);
    await stroke.moveBy(const Offset(60, 0));
    await stroke.moveBy(const Offset(0, 60));
    await stroke.moveBy(const Offset(-60, 0));
    await stroke.up();
    await waitForPixels(tester);
    final mark = (await tester.runAsync(project.read))!.strokes.single;
    expect(mark.filled, true);
    expect(mark.path.length, greaterThanOrEqualTo(4));
    await tester.tap(find.byTooltip('Undo'));
    await waitForPixels(tester);
    expect((await tester.runAsync(project.read))!.strokes, isEmpty);
  });
  testWidgets('All panels at narrow, regular, landscape and large widths', (
    tester,
  ) async {
    await openEditor(tester, Tool.adjust);
    for (final size in [
      const Size(320, 568),
      const Size(375, 812),
      const Size(844, 390),
      const Size(768, 1024),
      const Size(1024, 768),
      const Size(1440, 960),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      for (final tool in Tool.values) {
        final button = find.text(tool.en).last;
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$size / ${tool.en}');
        expect(find.text('Save').hitTestable(), findsOneWidget);
      }
    }
  });
}
