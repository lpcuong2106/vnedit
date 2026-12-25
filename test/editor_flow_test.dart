import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vnedit/edit.dart';
import 'package:vnedit/editor.dart';
import 'package:vnedit/projects.dart';

void main() {
  testWidgets('Edit, save a draft and undo from the mobile editor', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('vn-test-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final project = Project(dir);
    File('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png')
        .copySync(project.source.path);
    project.source.copySync(project.thumb.path);
    project.save(const Edit());
    await tester.pumpWidget(MaterialApp(home: Editor(project: project)));
    for (int i = 0; i < 100 && find.text('Adjust').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Adjust'), findsOneWidget);
    await tester.tap(find.byTooltip('Increase'));
    await tester.pumpAndSettle();
    expect((await tester.runAsync(project.read))?.tone.light, 1);
    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    expect(find.text('Edited'), findsOneWidget);
    await tester.tap(find.text('Edited'));
    await tester.pumpAndSettle();
    expect(find.text('Original'), findsOneWidget);
    await tester.tap(find.text('Crop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rotate'));
    await tester.pumpAndSettle();
    expect((await tester.runAsync(project.read))?.turns, 1);
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect((await tester.runAsync(project.read))?.turns, 0);
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Amber'));
    await tester.pumpAndSettle();
    expect((await tester.runAsync(project.read))?.look, Look.amber);
    await tester.tap(find.text('Portrait'));
    await tester.pumpAndSettle();
    expect((await tester.runAsync(project.read))?.look, Look.amber);
    await tester.tap(find.text('Petal'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Decrease'));
    await tester.pumpAndSettle();
    final saved = await tester.runAsync(project.read);
    expect(saved?.look, Look.petal);
    expect(saved?.strength, 99);
    expect(saved?.tone.light, 1);
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect((await tester.runAsync(project.read))?.look, Look.amber);
    for (final size in [
      const Size(320, 568),
      const Size(844, 390),
      const Size(1024, 768),
      const Size(768, 1024),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(find.text('Filters').hitTestable(), findsOneWidget);
      expect(find.text('Save').hitTestable(), findsOneWidget);
    }
  });
}
